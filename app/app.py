import os
import socket
from flask import Flask
import redis

app = Flask(__name__)

VERSION = os.getenv("APP_VERSION", "2.0")
REDIS_HOST = os.getenv("REDIS_HOST", "redis")
PASSWORD_FILE = os.getenv(
    "REDIS_PASSWORD_FILE",
    "/run/secrets/redis_password"
)

# Lecture du mot de passe depuis le fichier secret
with open(PASSWORD_FILE, "r") as f:
    REDIS_PASSWORD = f.read().strip()

# Connexion à Redis
r = redis.Redis(
    host=REDIS_HOST,
    port=6379,
    password=REDIS_PASSWORD,
    decode_responses=True
)

@app.route("/")
def index():
    compteur = r.incr("visites")
    hostname = socket.gethostname()

    return (
        f"Bienvenue sur notre application "
        f"(version {VERSION}) - conteneur {hostname} "
        f"- compteur {compteur}\n"
    )

@app.route("/health")
def health():
    if VERSION == "2.2":
        return "KO - panne volontaire\n", 500

    return "OK\n", 200

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)