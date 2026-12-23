import std/[os, json, strutils, times, math]
import db_connector/db_sqlite
import jester

const DB_PATH = "C:/carsharing/carsharing.db" # Я сюда вставил асболютный путь, потому что были проблемы с библиотекой Jester, по какой то причине он не хотел видеть БД-шку в проекте, пришлось создать в диске C отдельную папку под БД, так получилось
proc getPublicDir(): string =
  currentSourcePath().parentDir / "public"

proc openDb(): DbConn =
  result = open(DB_PATH, "", "", "")
  result.exec(sql"PRAGMA foreign_keys = ON")

proc getCars(): JsonNode =
  let db = openDb()
  defer: db.close()
  result = newJArray()
  let rows = db.getAllRows(sql"""
    SELECT c.id, c.brand, c.model, c.year, c.license_plate, c.status, c.fuel_level,
           cc.name, cc.description,
           t.name, t.price_per_minute, t.price_per_hour, t.price_per_day,
           l.name, l.address
    FROM cars c
    JOIN car_classes cc ON c.class_id = cc.id
    JOIN tariffs t ON c.tariff_id = t.id
    LEFT JOIN locations l ON c.location_id = l.id
    ORDER BY c.id
  """)
  for r in rows:
    result.add(%*{
      "id": r[0].parseInt,
      "brand": r[1],
      "model": r[2],
      "year": r[3].parseInt,
      "license_plate": r[4],
      "status": r[5],
      "fuel_level": r[6].parseInt,
      "class_name": r[7],
      "class_description": r[8],
      "tariff_name": r[9],
      "price_per_minute": r[10].parseFloat,
      "price_per_hour": r[11].parseFloat,
      "price_per_day": r[12].parseFloat,
      "location_name": r[13],
      "location_address": r[14]
    })

proc calcCost(startStr, endStr: string, pricePerHour, pricePerDay: float): float =
  try:
    let s = parse(startStr, "yyyy-MM-dd'T'HH:mm")
    let e = parse(endStr, "yyyy-MM-dd'T'HH:mm")
    let mins = (e - s).inMinutes.float
    if mins <= 0: return -1.0
    let hours = mins / 60.0
    if hours >= 24:
      result = (hours / 24.0) * pricePerDay
    else:
      result = hours * pricePerHour
    result = round(result * 100) / 100
  except:
    return -1.0

proc createBooking(userId, carId: int, startTime, endTime: string): JsonNode =
  let db = openDb()
  defer: db.close()

  if calcCost(startTime, endTime, 1.0, 1.0) < 0:
    return %*{"success": false, "error": "Некорректные даты"}

  let license = db.getValue(sql"SELECT driver_license FROM users WHERE id = ?", userId)
  if license.len == 0:
    return %*{"success": false, "error": "Для бронирования необходимы водительские права"}

  let conflict = db.getValue(sql"""
    SELECT COUNT(*) FROM bookings
    WHERE car_id = ? AND status = 'active'
      AND NOT (end_time <= ? OR start_time >= ?)
  """, carId, startTime, endTime).parseInt()
  if conflict > 0:
    return %*{"success": false, "error": "Автомобиль уже забронирован на эти даты"}

  let carRow = db.getRow(sql"""
    SELECT t.price_per_hour, t.price_per_day
    FROM cars c JOIN tariffs t ON c.tariff_id = t.id
    WHERE c.id = ?
  """, carId)
  if carRow.len == 0:
    return %*{"success": false, "error": "Автомобиль не найден"}

  let cost = calcCost(startTime, endTime, carRow[0].parseFloat, carRow[1].parseFloat)

  db.exec(sql"""
    INSERT INTO bookings (user_id, car_id, start_time, end_time, total_cost, status)
    VALUES (?, ?, ?, ?, ?, 'active')
  """, userId, carId, startTime, endTime, cost)
  let bookingId = db.getValue(sql"SELECT last_insert_rowid()").parseInt()

  db.exec(sql"""
    INSERT INTO payments (booking_id, amount, payment_method, status)
    VALUES (?, ?, 'card', 'paid')
  """, bookingId, cost)

  result = %*{"success": true, "booking_id": bookingId, "total_cost": cost}

proc getBookings(): JsonNode =
  let db = openDb()
  defer: db.close()
  result = newJArray()
  let rows = db.getAllRows(sql"""
    SELECT b.id, u.full_name, c.brand || ' ' || c.model,
           b.start_time, b.end_time, b.total_cost, b.status, b.created_at
    FROM bookings b
    JOIN users u ON b.user_id = u.id
    JOIN cars c ON b.car_id = c.id
    ORDER BY b.id DESC
  """)
  for r in rows:
    result.add(%*{
      "id": r[0].parseInt,
      "user_name": r[1],
      "car": r[2],
      "start_time": r[3],
      "end_time": r[4],
      "total_cost": r[5].parseFloat,
      "status": r[6],
      "created_at": r[7]
    })

# ===== API: список тарифов =====
proc getTariffs(): JsonNode =
  let db = openDb()
  defer: db.close()
  result = newJArray()
  let rows = db.getAllRows(sql"""
    SELECT id, name, price_per_minute, price_per_hour, price_per_day
    FROM tariffs ORDER BY id
  """)
  for r in rows:
    result.add(%*{
      "id": r[0].parseInt,
      "name": r[1],
      "price_per_minute": r[2].parseFloat,
      "price_per_hour": r[3].parseFloat,
      "price_per_day": r[4].parseFloat
    })

proc createTariff(name: string, ppm, pph, ppd: float): JsonNode =
  let db = openDb()
  defer: db.close()
  if name.strip().len == 0:
    return %*{"success": false, "error": "Название тарифа обязательно"}
  if ppm <= 0 or pph <= 0 or ppd <= 0:
    return %*{"success": false, "error": "Цены должны быть положительными"}
  let dup = db.getValue(sql"SELECT COUNT(*) FROM tariffs WHERE name = ?", name).parseInt()
  if dup > 0:
    return %*{"success": false, "error": "Тариф с таким названием уже существует"}
  db.exec(sql"""
    INSERT INTO tariffs (name, price_per_minute, price_per_hour, price_per_day)
    VALUES (?, ?, ?, ?)
  """, name, ppm, pph, ppd)
  let id = db.getValue(sql"SELECT last_insert_rowid()").parseInt()
  result = %*{"success": true, "tariff_id": id}

proc updateTariff(id: int, name: string, ppm, pph, ppd: float): JsonNode =
  let db = openDb()
  defer: db.close()
  if name.strip().len == 0:
    return %*{"success": false, "error": "Название тарифа обязательно"}
  if db.getValue(sql"SELECT COUNT(*) FROM tariffs WHERE id = ?", id).parseInt() == 0:
    return %*{"success": false, "error": "Тариф не найден"}
  if db.getValue(sql"SELECT COUNT(*) FROM tariffs WHERE name = ? AND id <> ?", name, id).parseInt() > 0:
    return %*{"success": false, "error": "Тариф с таким названием уже существует"}
  db.exec(sql"""
    UPDATE tariffs SET name = ?, price_per_minute = ?, price_per_hour = ?, price_per_day = ?
    WHERE id = ?
  """, name, ppm, pph, ppd, id)
  result = %*{"success": true}

proc deleteTariff(id: int): JsonNode =
  let db = openDb()
  defer: db.close()
  if db.getValue(sql"SELECT COUNT(*) FROM tariffs WHERE id = ?", id).parseInt() == 0:
    return %*{"success": false, "error": "Тариф не найден"}
  # Защита: нельзя удалить тариф, на который ссылаются автомобили
  let used = db.getValue(sql"SELECT COUNT(*) FROM cars WHERE tariff_id = ?", id).parseInt()
  if used > 0:
    return %*{"success": false, "error": "Тариф используется автомобилями и не может быть удалён"}
  db.exec(sql"DELETE FROM tariffs WHERE id = ?", id)
  result = %*{"success": true}

routes:
  get "/":
    redirect "/index.html"

  get "/index.html":
    let p = getPublicDir() / "index.html"
    if fileExists(p):
      resp readFile(p), "text/html; charset=utf-8"
    else:
      resp Http404, "Нет файла: " & p

  get "/style.css":
    let p = getPublicDir() / "style.css"
    if fileExists(p):
      resp readFile(p), "text/css; charset=utf-8"
    else:
      resp Http404, "Нет файла: " & p

  get "/script.js":
    let p = getPublicDir() / "script.js"
    if fileExists(p):
      resp readFile(p), "application/javascript; charset=utf-8"
    else:
      resp Http404, "Нет файла: " & p

  get "/api/cars":
    resp $getCars(), "application/json"

  get "/api/bookings":
    resp $getBookings(), "application/json"

  post "/api/book":
    try:
      let body = parseJson(request.body)
      let userId = body["user_id"].getInt
      let carId = body["car_id"].getInt
      let startTime = body["start_time"].getStr
      let endTime = body["end_time"].getStr
      resp $createBooking(userId, carId, startTime, endTime), "application/json"
    except:
      resp $(%*{"success": false, "error": getCurrentExceptionMsg()}), "application/json"

  get "/api/tariffs":
    resp $getTariffs(), "application/json"

  post "/api/tariffs":
    try:
      let body = parseJson(request.body)
      resp $createTariff(
        body["name"].getStr,
        body["price_per_minute"].getFloat,
        body["price_per_hour"].getFloat,
        body["price_per_day"].getFloat
      ), "application/json"
    except:
      resp $(%*{"success": false, "error": getCurrentExceptionMsg()}), "application/json"

  put "/api/tariffs/@id":
    try:
      let id = @"id".parseInt
      let body = parseJson(request.body)
      resp $updateTariff(
        id,
        body["name"].getStr,
        body["price_per_minute"].getFloat,
        body["price_per_hour"].getFloat,
        body["price_per_day"].getFloat
      ), "application/json"
    except:
      resp $(%*{"success": false, "error": getCurrentExceptionMsg()}), "application/json"

  delete "/api/tariffs/@id":
    try:
      let id = @"id".parseInt
      resp $deleteTariff(id), "application/json"
    except:
      resp $(%*{"success": false, "error": getCurrentExceptionMsg()}), "application/json"
      
echo "Сервер запущен: http://localhost:5000"
echo "Папка public: ", getPublicDir()
echo "index.html найден: ", fileExists(getPublicDir() / "index.html")
runForever()