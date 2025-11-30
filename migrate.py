import json
from sqlalchemy.orm import Session
from database import engine, SessionLocal
from models import Category, Product

def migrate_data():
    # Create tables
    from models import Base
    Base.metadata.create_all(bind=engine)

    db = SessionLocal()

    try:
        # Load categories
        print("Loading categories...")
        with open('categories.json', 'r') as f:
            categories_data = json.load(f)

        for cat_data in categories_data:
            category = Category(
                id=cat_data['id'],
                name=cat_data['name']
                # Remove description field
            )
            db.merge(category)
            print(f"Added category: {cat_data['name']} (ID: {cat_data['id']})")

        db.commit()
        print("Categories migrated successfully!")

        # Load products
        print("\nLoading products...")
        with open('inventory.json', 'r') as f:
            products_data = json.load(f)

        products_added = 0
        for prod_data in products_data:
            # Use category_id directly from the data
            category_id = prod_data.get('category_id')

            if all([prod_data.get('id'), prod_data.get('name'), prod_data.get('price') is not None,
                   prod_data.get('stock') is not None, category_id]):
                product = Product(
                    id=prod_data['id'],
                    name=prod_data['name'],
                    price=float(prod_data['price']),
                    stock=int(prod_data['stock']),
                    category_id=int(category_id)
                )
                db.merge(product)
                products_added += 1
                print(f"Added product: {prod_data['name']} (Category ID: {category_id})")    
            else:
                print(f"Skipping invalid product data: {prod_data}")

        db.commit()
        print(f"\nMigration completed successfully!")
        print(f"Products added: {products_added}")

    except Exception as e:
        db.rollback()
        print(f"Migration failed: {e}")
        import traceback
        traceback.print_exc()
    finally:
        db.close()

if __name__ == "__main__":
    migrate_data()
