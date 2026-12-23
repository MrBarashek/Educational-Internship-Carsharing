const API = "";

async function loadCars() {
  const res = await fetch(`${API}/api/cars`);
  const cars = await res.json();
  const list = document.getElementById("cars-list");
  list.innerHTML = "";
  cars.forEach(car => {
    const card = document.createElement("div");
    card.className = "car-card";
    card.innerHTML = `
      <h3>${car.brand} ${car.model} (${car.year})</h3>
      <span class="class">${car.class_name}</span>
      <div class="meta">Гос.номер: ${car.license_plate}</div>
      <div class="meta">Топливо: ${car.fuel_level}%</div>
      <div class="meta">Точка: ${car.location_name || "—"} (${car.location_address || ""})</div>
      <div class="price">${car.price_per_hour} ₽/час · ${car.price_per_day} ₽/сутки</div>
      <button onclick='openBooking(${car.id}, "${car.brand} ${car.model}")'
        ${car.status !== "available" ? "disabled" : ""}>
        Забронировать
      </button>
    `;
    list.appendChild(card);
  });
}

function openBooking(carId, name) {
  document.getElementById("book-car-id").value = carId;
  document.getElementById("booking-car-name").textContent = name;
  document.getElementById("booking-modal").classList.remove("hidden");
  document.getElementById("booking-result").textContent = "";
}

document.getElementById("cancel-btn").addEventListener("click", () => {
  document.getElementById("booking-modal").classList.add("hidden");
});

document.getElementById("booking-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const payload = {
    user_id: parseInt(document.getElementById("book-user-id").value),
    car_id: parseInt(document.getElementById("book-car-id").value),
    start_time: document.getElementById("book-start").value,
    end_time: document.getElementById("book-end").value
  };
  const res = await fetch(`${API}/api/book`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(payload)
  });
  const data = await res.json();
  const resultEl = document.getElementById("booking-result");
  if (data.success) {
    resultEl.style.color = "#2b8a3e";
    resultEl.textContent = `✅ Бронь #${data.booking_id} создана. Стоимость: ${data.total_cost} ₽`;
    setTimeout(() => {
      document.getElementById("booking-modal").classList.add("hidden");
      loadBookings();
    }, 1500);
  } else {
    resultEl.style.color = "#c92a2a";
    resultEl.textContent = `❌ ${data.error}`;
  }
});

async function loadBookings() {
  const res = await fetch(`${API}/api/bookings`);
  const bookings = await res.json();
  const list = document.getElementById("bookings-list");
  if (bookings.length === 0) {
    list.textContent = "Пока нет бронирований";
    return;
  }
  list.innerHTML = bookings.map(b => `
    <div class="booking-row">
      <div>#${b.id}</div>
      <div>${b.user_name}</div>
      <div>${b.car}</div>
      <div>${b.start_time} → ${b.end_time}</div>
      <div class="status">${b.total_cost} ₽</div>
    </div>
  `).join("");
}

loadCars();
loadBookings();