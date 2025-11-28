from flask import Flask, request, jsonify
from flask_cors import CORS
import mysql.connector
import hashlib
import jwt
from datetime import datetime, timedelta
import base64

app = Flask(__name__)
CORS(app)

# Configuración BD
DB_CONFIG = {
    'host': 'localhost',
    'user': 'root', 
    'password': '',
    'database': 'paquexpress_db'
}

SECRET_KEY = "clave_secreta_paquexpress"

def md5_hash(password):
    """Generar hash MD5 de una contraseña"""
    return hashlib.md5(password.encode('utf-8')).hexdigest()

@app.route('/')
def root():
    return jsonify({"message": "API Paquexpress FUNCIONANDO"})

@app.route('/api/login', methods=['POST', 'OPTIONS'])
def login():
    if request.method == 'OPTIONS':
        return '', 200
        
    try:
        data = request.get_json()
        email = data.get('email')
        password = data.get('password')
        
        if not email or not password:
            return jsonify({"success": False, "message": "Email y contraseña son requeridos"})
        
        conn = mysql.connector.connect(**DB_CONFIG)
        cursor = conn.cursor(dictionary=True)
        
        cursor.execute("SELECT * FROM usuarios WHERE email = %s", (email,))
        usuario = cursor.fetchone()
        
        if not usuario:
            return jsonify({"success": False, "message": "Usuario no encontrado"})
        
        # Verificar contraseña con MD5
        hashed_password = md5_hash(password)
        if hashed_password == usuario['password']:
            token = jwt.encode({
                "user_id": usuario['id'],
                "exp": datetime.utcnow() + timedelta(hours=24)
            }, SECRET_KEY, algorithm="HS256")
            
            return jsonify({
                "success": True,
                "access_token": token,
                "user_id": usuario['id'],
                "user_name": usuario['nombre']
            })
        else:
            return jsonify({"success": False, "message": "Contraseña incorrecta"})
            
    except Exception as e:
        return jsonify({"success": False, "message": f"Error: {str(e)}"})
    finally:
        if 'cursor' in locals():
            cursor.close()
        if 'conn' in locals() and conn.is_connected():
            conn.close()

@app.route('/api/paquetes/<int:user_id>', methods=['GET'])
def get_paquetes(user_id):
    try:
        conn = mysql.connector.connect(**DB_CONFIG)
        cursor = conn.cursor(dictionary=True)
        
        cursor.execute("SELECT id, id_unico, direccion, estado, latitud, longitud FROM paquetes WHERE agente_id = %s AND estado != 'entregado'", (user_id,))
        paquetes = cursor.fetchall()
        return jsonify({"success": True, "paquetes": paquetes})
        
    except Exception as e:
        return jsonify({"success": False, "message": str(e)})
    finally:
        if 'cursor' in locals():
            cursor.close()
        if 'conn' in locals() and conn.is_connected():
            conn.close()

@app.route('/api/entregas', methods=['POST', 'OPTIONS'])
def registrar_entrega():
    if request.method == 'OPTIONS':
        return '', 200
        
    try:
        data = request.get_json()
        package_id = data.get('paquete_id')
        agent_id = data.get('agente_id')
        photo_evidence = data.get('foto_evidencia')
        latitude = data.get('latitud')
        longitude = data.get('longitud')
        
        conn = mysql.connector.connect(**DB_CONFIG)
        cursor = conn.cursor()
        
        # Insertar entrega
        cursor.execute("""
            INSERT INTO entregas (paquete_id, agente_id, foto_evidencia, latitud, longitud) 
            VALUES (%s, %s, %s, %s, %s)
        """, (package_id, agent_id, photo_evidence, latitude, longitude))
        
        # Actualizar estado del paquete
        cursor.execute("UPDATE paquetes SET estado = 'entregado' WHERE id = %s", (package_id,))
        
        conn.commit()
        
        return jsonify({"success": True, "message": "Entrega registrada exitosamente"})
        
    except Exception as e:
        return jsonify({"success": False, "message": f"Error: {str(e)}"})
    finally:
        if 'cursor' in locals():
            cursor.close()
        if 'conn' in locals() and conn.is_connected():
            conn.close()

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8000, debug=True)