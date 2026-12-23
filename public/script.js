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

async function loadTariffs() {
  const res = await fetch(`/api/tariffs`);
  const tariffs = await res.json();
  const list = document.getElementById("tariffs-list");
  if (tariffs.length === 0) {
    list.textContent = "Тарифов пока нет";
    return;
  }
  list.innerHTML = tariffs.map(t => `
    <div class="tariff-row" data-id="${t.id}">
      <div>${t.name}</div>
      <div>${t.price_per_minute} ₽/мин</div>
      <div>${t.price_per_hour} ₽/час</div>
      <div>${t.price_per_day} ₽/сутки</div>
      <div class="actions">
        <button class="edit-tariff" title="Редактировать">✏️</button>
        <button class="delete-tariff" title="Удалить">🗑️</button>
      </div>
    </div>
  `).join("");

  list.querySelectorAll(".tariff-row").forEach(row => {
    const id = parseInt(row.dataset.id);
    const tariff = tariffs.find(t => t.id === id);
    row.querySelector(".edit-tariff").onclick = () => openTariffEdit(tariff);
    row.querySelector(".delete-tariff").onclick = () => removeTariff(id);
  });
}

function openTariffModal(mode, tariff = null) {
  document.getElementById("tariff-modal-title").textContent =
    mode === "create" ? "Новый тариф" : "Редактирование тарифа";
  document.getElementById("tariff-id").value = tariff ? tariff.id : "";
  document.getElementById("tariff-name").value = tariff ? tariff.name : "";
  document.getElementById("tariff-ppm").value = tariff ? tariff.price_per_minute : "";
  document.getElementById("tariff-pph").value = tariff ? tariff.price_per_hour : "";
  document.getElementById("tariff-ppd").value = tariff ? tariff.price_per_day : "";
  document.getElementById("tariff-result").textContent = "";
  document.getElementById("tariff-modal").classList.remove("hidden");
}

function openTariffEdit(tariff) {
  openTariffModal("edit", tariff);
}

document.getElementById("add-tariff-btn").addEventListener("click", () => {
  openTariffModal("create");
});

document.getElementById("tariff-cancel").addEventListener("click", () => {
  document.getElementById("tariff-modal").classList.add("hidden");
});

document.getElementById("tariff-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const id = document.getElementById("tariff-id").value;
  const payload = {
    name: document.getElementById("tariff-name").value,
    price_per_minute: parseFloat(document.getElementById("tariff-ppm").value),
    price_per_hour: parseFloat(document.getElementById("tariff-pph").value),
    price_per_day: parseFloat(document.getElementById("tariff-ppd").value)
  };
  const url = id ? `/api/tariffs/${id}` : "/api/tariffs";
  const method = id ? "PUT" : "POST";
  const res = await fetch(url, {
    method,
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(payload)
  });
  const data = await res.json();
  const resultEl = document.getElementById("tariff-result");
  if (data.success) {
    resultEl.style.color = "#2b8a3e";
    resultEl.textContent = "✅ Сохранено";
    setTimeout(() => {
      document.getElementById("tariff-modal").classList.add("hidden");
      loadTariffs();
    }, 700);
  } else {
    resultEl.style.color = "#c92a2a";
    resultEl.textContent = `❌ ${data.error}`;
  }
});

async function removeTariff(id) {
  if (!confirm("Удалить тариф?")) return;
  const res = await fetch(`/api/tariffs/${id}`, { method: "DELETE" });
  const data = await res.json();
  if (data.success) {
    loadTariffs();
  } else {
    alert(`Ошибка: ${data.error}`);
  }
}

loadTariffs();