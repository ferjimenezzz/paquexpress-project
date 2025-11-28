from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import mysql.connector
import bcrypt
import jwt
from datetime import datetime, timedelta
import base64

app = FastAPI()

# Configurar CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Configuración BD
DB_CONFIG = {
    'host': 'localhost',
    'user': 'root', 
    'password': '',
    'database': 'paquexpress_db'
}

SECRET_KEY = "clave_secreta_paquexpress"

class UserLogin(BaseModel):
    email: str
    password: str

class DeliveryData(BaseModel):
    paquete_id: int
    agente_id: int
    foto_evidencia: str
    latitud: float
    longitud: float

@app.get("/")
def root():
    return {"message": "API Paquexpress FUNCIONANDO"}

@app.post("/api/login")
def login(user: UserLogin):
    try:
        conn = mysql.connector.connect(**DB_CONFIG)
        cursor = conn.cursor(dictionary=True)
        
        cursor.execute("SELECT * FROM usuarios WHERE email = %s", (user.email,))
        usuario = cursor.fetchone()
        
        if not usuario:
            return {"success": False, "message": "Usuario no encontrado"}
        
        # Verificar contraseña
        if bcrypt.checkpw(user.password.encode('utf-8'), usuario['password'].encode('utf-8')):
            token = jwt.encode({
                "user_id": usuario['id'],
                "exp": datetime.utcnow() + timedelta(hours=24)
            }, SECRET_KEY, algorithm="HS256")
            
            return {
                "success": True,
                "access_token": token,
                "user_id": usuario['id'],
                "user_name": usuario['nombre']
            }
        else:
            return {"success": False, "message": "Contraseña incorrecta"}
            
    except Exception as e:
        return {"success": False, "message": f"Error: {str(e)}"}
    finally:
        if 'cursor' in locals():
            cursor.close()
        if 'conn' in locals() and conn.is_connected():
            conn.close()

@app.get("/api/paquetes/{user_id}")
def get_paquetes(user_id: int):
    try:
        conn = mysql.connector.connect(**DB_CONFIG)
        cursor = conn.cursor(dictionary=True)
        
        cursor.execute("SELECT id, id_unico, direccion, estado, latitud, longitud FROM paquetes WHERE agente_id = %s AND estado != 'entregado'", (user_id,))
        paquetes = cursor.fetchall()
        return {"success": True, "paquetes": paquetes}
        
    except Exception as e:
        return {"success": False, "message": str(e)}
    finally:
        if 'cursor' in locals():
            cursor.close()
        if 'conn' in locals() and conn.is_connected():
            conn.close()

@app.post("/api/entregas")
def registrar_entrega(delivery: DeliveryData):
    try:
        conn = mysql.connector.connect(**DB_CONFIG)
        cursor = conn.cursor()
        
        # Insertar entrega
        cursor.execute("""
            INSERT INTO entregas (paquete_id, agente_id, foto_evidencia, latitud, longitud) 
            VALUES (%s, %s, %s, %s, %s)
        """, (delivery.paquete_id, delivery.agente_id, delivery.foto_evidencia, delivery.latitud, delivery.longitud))
        
        # Actualizar estado del paquete
        cursor.execute("UPDATE paquetes SET estado = 'entregado' WHERE id = %s", (delivery.paquete_id,))
        
        conn.commit()
        
        return {"success": True, "message": "Entrega registrada exitosamente"}
        
    except Exception as e:
        return {"success": False, "message": f"Error: {str(e)}"}
    finally:
        if 'cursor' in locals():
            cursor.close()
        if 'conn' in locals() and conn.is_connected():
            conn.close()

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000, reload=True)