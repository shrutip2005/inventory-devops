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
        products = db.query(Product, Category.name.label('category_name'))\
            .join(Category, Product.category_id == Category.id)\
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
    uvicorn.run(app, host="0.0.0.0", port=8002)  # CHANGED TO PORT 8001
