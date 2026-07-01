# main.py — Linux Server Monitoring API

from fastapi import FastAPI
import psutil
import sqlite3
import datetime
import os

# --- Create the FastAPI app ---
app = FastAPI(
    title="Linux Server Monitor",
    description="API for monitoring CPU, RAM, Disk, and Processes",
    version="1.0.0"
)

# --- Database setup ---
DB_PATH = os.path.join(os.path.dirname(__file__), "../logs/metrics.db")
DB_PATH = os.path.realpath(DB_PATH)

def init_db():
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS metrics (
            id        INTEGER PRIMARY KEY AUTOINCREMENT,
            timestamp TEXT,
            type      TEXT,
            value     REAL,
            details   TEXT
        )
    ''')
    conn.commit()
    conn.close()

def save_metric(metric_type, value, details=""):
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute(
        "INSERT INTO metrics (timestamp, type, value, details) VALUES (?, ?, ?, ?)",
        (datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S'), metric_type, value, details)
    )
    conn.commit()
    conn.close()

# --- Initialize database on startup ---
init_db()

# =====================
# ROUTES
# =====================

@app.get("/")
def home():
    return {
        "message": "Linux Server Monitor API is running!",
        "endpoints": ["/cpu", "/memory", "/disk", "/processes", "/logs"]
    }

@app.get("/cpu")
def get_cpu():
    cpu_percent = psutil.cpu_percent(interval=1)
    cpu_cores   = psutil.cpu_count()
    load_avg    = psutil.getloadavg()

    save_metric("cpu", cpu_percent, f"cores={cpu_cores}")

    return {
        "cpu_usage_percent": cpu_percent,
        "cpu_cores":         cpu_cores,
        "load_avg_1m":       load_avg[0],
        "load_avg_5m":       load_avg[1],
        "load_avg_15m":      load_avg[2]
    }

@app.get("/memory")
def get_memory():
    ram  = psutil.virtual_memory()
    swap = psutil.swap_memory()

    save_metric("memory", ram.percent, f"used={ram.used}")

    return {
        "ram_total_mb":     round(ram.total / 1024 / 1024, 2),
        "ram_used_mb":      round(ram.used / 1024 / 1024, 2),
        "ram_available_mb": round(ram.available / 1024 / 1024, 2),
        "ram_usage_percent": ram.percent,
        "swap_total_mb":    round(swap.total / 1024 / 1024, 2),
        "swap_used_mb":     round(swap.used / 1024 / 1024, 2),
        "swap_usage_percent": swap.percent
    }

@app.get("/disk")
def get_disk():
    partitions = psutil.disk_partitions()
    disk_data  = []

    for partition in partitions:
        try:
            usage = psutil.disk_usage(partition.mountpoint)
            disk_data.append({
                "device":        partition.device,
                "mountpoint":    partition.mountpoint,
                "total_gb":      round(usage.total / 1024 / 1024 / 1024, 2),
                "used_gb":       round(usage.used / 1024 / 1024 / 1024, 2),
                "free_gb":       round(usage.free / 1024 / 1024 / 1024, 2),
                "usage_percent": usage.percent
            })
            save_metric("disk", usage.percent, partition.mountpoint)
        except PermissionError:
            continue

    return {"disks": disk_data}

@app.get("/processes")
def get_processes():
    processes = []

    for proc in psutil.process_iter(['pid', 'name', 'cpu_percent', 'memory_percent', 'status']):
        try:
            processes.append({
                "pid":            proc.info['pid'],
                "name":           proc.info['name'],
                "cpu_percent":    proc.info['cpu_percent'],
                "memory_percent": round(proc.info['memory_percent'], 2),
                "status":         proc.info['status']
            })
        except (psutil.NoSuchProcess, psutil.AccessDenied):
            continue

    # Sort by CPU usage, highest first
    processes = sorted(processes, key=lambda x: x['cpu_percent'], reverse=True)

    return {
        "total_processes": len(processes),
        "top_processes":   processes[:10]
    }

@app.get("/logs")
def get_logs():
    log_dir = os.path.join(os.path.dirname(__file__), "../logs")
    log_dir = os.path.realpath(log_dir)
    logs    = {}

    log_files = ["cpu_usage.log", "memory.log", "disk_usage.log", "backup.log", "cleanup.log"]

    for log_file in log_files:
        log_path = os.path.join(log_dir, log_file)
        if os.path.exists(log_path):
            with open(log_path, 'r') as f:
                lines = f.readlines()
                logs[log_file] = [line.strip() for line in lines[-20:]]
        else:
            logs[log_file] = []

    return {"logs": logs}
