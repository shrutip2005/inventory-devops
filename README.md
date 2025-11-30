DevOps & Backend Challenge – Legacy Inventory System Migration

Project Summary
This project modernizes a legacy inventory system that originally relied on static JSON files. The goal was to migrate the system into a robust backend architecture using a SQL database, RESTful APIs, Nginx reverse proxy, systemd service management, and secure public access via ngrok.

Tech Stack
- Backend: FastAPI (Python)
- Database: SQLite + SQLAlchemy ORM
- Web Server: Nginx Reverse Proxy
- Process Manager: systemd
- Public Access: Ngrok
- OS: Ubuntu (WSL2)

Migration Workflow
1. Parse and validate legacy JSON files.
2. Create SQLAlchemy models.
3. Generate SQLite schema.
4. Insert transformed JSON data into relational tables.
5. Run verification script to ensure data integrity.

Running the migration:
python migrate.py

Running the API:
pip install -r requirements.txt
python migrate.py
uvicorn main:app --host 127.0.0.1 --port 8000

Public Demo:
https://wambly-uncancelled-donita.ngrok-free.dev/api/products

API Endpoints:
- GET /api/products — Returns all products
- POST /api/order — Calculates order price, validates stock

Example request:
{
  "items": [
    {"product_id": 1, "quantity": 3}
  ]
}

Included Screenshots:
- Migration proof
- SQLite DB validation
- API tests
- systemd service status
- Nginx reverse proxy test
- ngrok public access test

Demonstrated Skills:
- Legacy system modernization
- API development with FastAPI
- ORM-based data modelling
- Nginx reverse proxy configuration
- Linux service setup using systemd
- Production-style deployment workflow
- Secure public exposure using ngrok
