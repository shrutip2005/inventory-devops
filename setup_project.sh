cat > /home/shruti/setup_project.sh << 'EOF'
#!/bin/bash

# Setup script for Inventory Migration Project - Shruti

echo "🚀 Setting up Inventory Migration Project for Shruti..."

# Navigate to project directory
cd /home/shruti/inventory-migration

# Create requirements.txt
echo "📦 Creating requirements.txt..."
cat > requirements.txt << 'REQ_EOF'
fastapi==0.104.1
uvicorn==0.24.0
sqlalchemy==2.0.23
pydantic==2.5.0
REQ_EOF

# Create lib.py
echo "📚 Creating lib.py..."
cat > lib.py << 'LIB_EOF'
def calculate_price(unit_price, quantity):
    """
    Calculate total price based on unit price and quantity.
    This is the legacy business logic that must be used.
    """
    return unit_price * quantity
LIB_EOF

# Create models.py
echo "🗄️ Creating models.py..."
cat > models.py << 'MODELS_EOF'
from sqlalchemy import create_engine, Column, Integer, String, Float, ForeignKey
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import relationship

Base = declarative_base()

class Category(Base):
    __tablename__ = 'categories'
    
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String, unique=True, index=True)
    description = Column(String, nullable=True)
    
    products = relationship("Product", back_populates="category")

class Product(Base):
    __tablename__ = 'products'
    
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String, index=True)
    price = Column(Float)
    stock = Column(Integer)
    category_id = Column(Integer, ForeignKey('categories.id'))
    
    category = relationship("Category", back_populates="products")
MODELS_EOF

# Create database.py
echo "💾 Creating database.py..."
cat > database.py << 'DB_EOF'
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from models import Base

SQLALCHEMY_DATABASE_URL = "sqlite:///./inventory.db"

engine = create_engine(
    SQLALCHEMY_DATABASE_URL, connect_args={"check_same_thread": False}
)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

def create_tables():
    Base.metadata.create_all(bind=engine)
DB_EOF

# Create migrate.py
echo "🔄 Creating migrate.py..."
cat > migrate.py << 'MIGRATE_EOF'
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
                name=cat_data['name'],
                description=cat_data.get('description', '')
            )
            db.merge(category)
            print(f"Added category: {cat_data['name']} (ID: {cat_data['id']})")
        
        db.commit()
        print("Categories migrated successfully!")
        
        # Load products
        print("Loading products...")
        with open('inventory.json', 'r') as f:
            products_data = json.load(f)
        
        products_added = 0
        for prod_data in products_data:
            product = Product(
                id=prod_data['id'],
                name=prod_data['name'],
                price=prod_data['price'],
                stock=prod_data['stock'],
                category_id=prod_data['category_id']
            )
            db.merge(product)
            products_added += 1
            print(f"Added product: {prod_data['name']} (Category ID: {prod_data['category_id']})")
        
        db.commit()
        print(f"Migration completed successfully!")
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
MIGRATE_EOF

# Create main.py
echo "🌐 Creating main.py..."
cat > main.py << 'MAIN_EOF'
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from database import SessionLocal, create_tables
from models import Product, Category
import lib

app = FastAPI()

# Create tables on startup
@app.on_event("startup")
def startup_event():
    create_tables()

class OrderRequest(BaseModel):
    product_id: int
    quantity: int

class ProductResponse(BaseModel):
    id: int
    name: str
    price: float
    stock: int
    category_id: int
    category_name: str
    
    class Config:
        from_attributes = True

@app.get("/api/products", response_model=list[ProductResponse])
def get_products():
    db = SessionLocal()
    try:
        products = db.query(Product, Category.name.label('category_name'))\\
            .join(Category, Product.category_id == Category.id)\\
            .all()
        
        return [
            ProductResponse(
                id=product.id,
                name=product.name,
                price=product.price,
                stock=product.stock,
                category_id=product.category_id,
                category_name=category_name
            )
            for product, category_name in products
        ]
    finally:
        db.close()

@app.post("/api/order")
def create_order(order: OrderRequest):
    db = SessionLocal()
    try:
        product = db.query(Product).filter(Product.id == order.product_id).first()
        if not product:
            raise HTTPException(status_code=404, detail="Product not found")
        
        if product.stock < order.quantity:
            raise HTTPException(status_code=400, detail="Insufficient stock")
        
        total_price = lib.calculate_price(product.price, order.quantity)
        
        product.stock -= order.quantity
        db.commit()
        
        return {
            "product_id": product.id,
            "product_name": product.name,
            "quantity": order.quantity,
            "unit_price": product.price,
            "total_price": total_price,
            "remaining_stock": product.stock
        }
    except HTTPException:
        db.rollback()
        raise
    except Exception as e:
        db.rollback()
        raise HTTPException(status_code=500, detail=str(e))
    finally:
        db.close()

@app.get("/")
def read_root():
    return {"message": "Inventory API is running"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
MAIN_EOF

# Create verify_db.py
echo "🔍 Creating verify_db.py..."
cat > verify_db.py << 'VERIFY_EOF'
from database import SessionLocal
from models import Product, Category

def verify_data():
    db = SessionLocal()
    
    try:
        print("=== Categories ===")
        categories = db.query(Category).all()
        for cat in categories:
            print(f"ID: {cat.id}, Name: {cat.name}, Description: {cat.description}")
        
        print("\\n=== Products ===")
        products = db.query(Product).all()
        for prod in products:
            print(f"ID: {prod.id}, Name: {prod.name}, Price: {prod.price}, Stock: {prod.stock}, Category ID: {prod.category_id}")
        
        print(f"\\nTotal categories: {len(categories)}")
        print(f"Total products: {len(products)}")
        
        # Test the JOIN for the required screenshot
        print("\\n=== JOIN Query Results (for db_proof.png) ===")
        joined_data = db.query(Product, Category.name.label('category_name'))\\
            .join(Category, Product.category_id == Category.id)\\
            .all()
        
        for product, category_name in joined_data:
            print(f"Product: {product.name}, Category: {category_name}, Price: ${product.price}, Stock: {product.stock}")
        
    except Exception as e:
        print(f"Verification failed: {e}")
        import traceback
        traceback.print_exc()
    finally:
        db.close()

if __name__ == "__main__":
    verify_data()
VERIFY_EOF

# Create test_api.py
echo "🧪 Creating test_api.py..."
cat > test_api.py << 'TEST_EOF'
import requests
import json

def test_api():
    base_url = "http://localhost:8000"
    
    try:
        # Test GET /api/products
        print("=== Testing GET /api/products ===")
        response = requests.get(f"{base_url}/api/products")
        print(f"Status: {response.status_code}")
        if response.status_code == 200:
            products = response.json()
            print(f"Retrieved {len(products)} products")
            for product in products[:3]:
                print(f"  - {product['name']}: ${product['price']} (Stock: {product['stock']})")
        
        # Test POST /api/order
        print("\\n=== Testing POST /api/order ===")
        order_data = {
            "product_id": 101,
            "quantity": 2
        }
        response = requests.post(f"{base_url}/api/order", json=order_data)
        print(f"Status: {response.status_code}")
        if response.status_code == 200:
            order_result = response.json()
            print("Order successful!")
            print(f"Product: {order_result['product_name']}")
            print(f"Quantity: {order_result['quantity']}")
            print(f"Total Price: ${order_result['total_price']}")
            print(f"Remaining Stock: {order_result['remaining_stock']}")
        else:
            print(f"Error: {response.text}")
            
    except Exception as e:
        print(f"API test failed: {e}")

if __name__ == "__main__":
    test_api()
TEST_EOF

# Create nginx configuration
echo "🌐 Creating nginx_inventory.conf..."
cat > nginx_inventory.conf << 'NGINX_EOF'
server {
    listen 80;
    server_name localhost;

    location /api/ {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
NGINX_EOF

# Create systemd service file
echo "⚙️ Creating systemd service..."
sudo mkdir -p /etc/systemd/system
cat > inventory.service << 'SERVICE_EOF'
[Unit]
Description=Inventory FastAPI Application
After=network.target

[Service]
Type=simple
User=shruti
WorkingDirectory=/home/shruti/inventory-migration
Environment=PATH=/home/shruti/inventory-migration/venv/bin
ExecStart=/home/shruti/inventory-migration/venv/bin/python /home/shruti/inventory-migration/main.py
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE_EOF

echo "✅ All project files created successfully!"
echo ""
echo "🎯 Next steps:"
echo "1. Create Python virtual environment: python3 -m venv venv"
echo "2. Activate: source venv/bin/activate"
echo "3. Install: pip install -r requirements.txt"
echo "4. Run migration: python migrate.py"
echo "5. Test: python main.py"
EOF

# Make the script executable
chmod +x /home/shruti/setup_project.sh

echo "📦 Setup script created at: /home/shruti/setup_project.sh"
echo "🚀 Run it with: ./setup_project.sh"
EOF
