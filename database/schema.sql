CREATE TABLE IF NOT EXISTS car_classes (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name TEXT NOT NULL,
    email TEXT NOT NULL UNIQUE,
    phone TEXT NOT NULL,
    driver_license TEXT,
    balance REAL DEFAULT 0,
    created_at TEXT DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS locations (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    address TEXT NOT NULL,
    latitude REAL,
    longitude REAL
);

CREATE TABLE IF NOT EXISTS tariffs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    price_per_minute REAL NOT NULL,
    price_per_hour REAL NOT NULL,
    price_per_day REAL NOT NULL
);

CREATE TABLE IF NOT EXISTS cars (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    brand TEXT NOT NULL,
    model TEXT NOT NULL,
    year INTEGER,
    license_plate TEXT NOT NULL UNIQUE,
    class_id INTEGER NOT NULL,
    tariff_id INTEGER NOT NULL,
    location_id INTEGER,
    status TEXT DEFAULT 'available',
    fuel_level INTEGER DEFAULT 100,
    FOREIGN KEY (class_id) REFERENCES car_classes(id),
    FOREIGN KEY (tariff_id) REFERENCES tariffs(id),
    FOREIGN KEY (location_id) REFERENCES locations(id)
);

CREATE TABLE IF NOT EXISTS bookings (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER NOT NULL,
    car_id INTEGER NOT NULL,
    start_time TEXT NOT NULL,
    end_time TEXT NOT NULL,
    total_cost REAL,
    status TEXT DEFAULT 'active',
    created_at TEXT DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id),
    FOREIGN KEY (car_id) REFERENCES cars(id)
);

CREATE TABLE IF NOT EXISTS payments (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    booking_id INTEGER NOT NULL,
    amount REAL NOT NULL,
    payment_method TEXT DEFAULT 'card',
    status TEXT DEFAULT 'paid',
    paid_at TEXT DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (booking_id) REFERENCES bookings(id)
);

INSERT INTO car_classes (name, description) VALUES
  ('Эконом', 'Недорогие городские автомобили'),
  ('Комфорт', 'Просторные и удобные автомобили'),
  ('Бизнес', 'Премиальные автомобили с полным набором опций');

INSERT INTO tariffs (name, price_per_minute, price_per_hour, price_per_day) VALUES
  ('Стандарт', 8.0, 300.0, 2500.0),
  ('Комфорт', 12.0, 450.0, 3800.0),
  ('Бизнес', 20.0, 700.0, 6000.0);

INSERT INTO locations (name, address, latitude, longitude) VALUES
  ('Центр', 'ул. Ленина, 1', 55.7558, 37.6173),
  ('Аэропорт', 'Терминал А', 55.9726, 37.4145),
  ('Вокзал', 'пл. Восстания, 2', 55.7762, 37.5858);

INSERT INTO cars (brand, model, year, license_plate, class_id, tariff_id, location_id, status, fuel_level) VALUES
  ('Lada', 'Granta', 2022, 'А001АА77', 1, 1, 1, 'available', 85),
  ('Kia', 'Rio', 2023, 'В002ВВ77', 1, 1, 2, 'available', 90),
  ('Toyota', 'Camry', 2023, 'С003СС77', 2, 2, 1, 'available', 100),
  ('BMW', '5 Series', 2022, 'Е004ЕЕ77', 3, 3, 3, 'available', 95),
  ('Hyundai', 'Solaris', 2023, 'К005КК77', 1, 1, 1, 'available', 70);

INSERT INTO users (full_name, email, phone, driver_license, balance) VALUES
  ('Иванов Иван Иванович', 'ivanov@test.ru', '+7 (900) 123-45-67', '77 12 345678', 5000.0),
  ('Петров Пётр Петрович', 'petrov@test.ru', '+7 (900) 765-43-21', '77 98 765432', 3000.0);
