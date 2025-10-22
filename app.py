from flask import Flask, request, render_template_string
import pickle
import subprocess
import os
import sqlite3
import random

app = Flask(__name__)

# Vulnerability: Hardcoded credentials
PASSWORD = "admin123"
API_KEY = "sk-1234567890abcdef"
SECRET_KEY = "hardcoded-secret-key-12345"

# Vulnerability: SQL Injection
@app.route('/user/<username>')
def get_user(username):
    conn = sqlite3.connect('users.db')
    cursor = conn.cursor()
    # Vulnerable: Direct string concatenation
    query = "SELECT * FROM users WHERE username = '" + username + "'"
    cursor.execute(query)
    result = cursor.fetchall()
    conn.close()
    return str(result)

# Vulnerability: Command Injection
@app.route('/ping')
def ping_host():
    hostname = request.args.get('host', 'localhost')
    # Vulnerable: Unsanitized user input in shell command
    command = "ping -c 1 " + hostname
    result = os.system(command)
    return f"Ping executed with result: {result}"

# Vulnerability: Deserialization (pickle)
@app.route('/load')
def load_data():
    filepath = request.args.get('file', 'data.pkl')
    # Vulnerable: Loading untrusted pickle data
    with open(filepath, 'rb') as f:
        data = pickle.load(f)
    return str(data)

# Vulnerability: Server-Side Template Injection (SSTI)
@app.route('/hello')
def hello():
    name = request.args.get('name', 'Guest')
    # Vulnerable: User input directly in template
    template = '<h1>Hello ' + name + '!</h1>'
    return render_template_string(template)

# Vulnerability: Using eval
@app.route('/calc')
def calculate():
    expression = request.args.get('expr', '1+1')
    # Vulnerable: eval on user input
    result = eval(expression)
    return str(result)

# Vulnerability: Insecure random for security purposes
@app.route('/token')
def generate_token():
    # Vulnerable: Using random instead of secrets
    token = random.randint(1000, 9999)
    return str(token)

# Vulnerability: Path traversal
@app.route('/file')
def read_file():
    filename = request.args.get('name', 'default.txt')
    # Vulnerable: No path validation
    with open(filename, 'r') as f:
        content = f.read()
    return content

# Vulnerability: Weak assertion for access control
@app.route('/admin')
def admin_only():
    user = request.args.get('user', 'guest')
    # Vulnerable: Assert for security check
    assert user == "admin", "Not authorized"
    return "Secret admin data"

# Vulnerability: Debug mode enabled
if __name__ == '__main__':
    app.run(host='0.0.0.0', port=3000, debug=True)
