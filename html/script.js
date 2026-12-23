let currentVehicles = {};
let myLicense = "";
let isAdmin = false;

window.addEventListener("message", function(event) {
    const data = event.data;

    if (data.action === "open") {
        currentVehicles = data.vehicles || {};
        myLicense = data.myLicense || "";
        isAdmin = data.isAdmin || false;

        document.getElementById("my-license").innerText = myLicense;
        
        const adminTabBtn = document.getElementById("tab-admin-btn");
        if (isAdmin) {
            adminTabBtn.classList.remove("hidden");
        } else {
            adminTabBtn.classList.add("hidden");
            switchTab("my-vehicles");
        }

        renderUI();
        document.getElementById("app").classList.remove("hidden");
    } else if (data.action === "update") {
        currentVehicles = data.vehicles || {};
        myLicense = data.myLicense || myLicense;
        isAdmin = data.isAdmin !== undefined ? data.isAdmin : isAdmin;

        document.getElementById("my-license").innerText = myLicense;
        renderUI();
    }
});

// Kopiowanie licencji do schowka po kliknięciu
document.getElementById("my-license").addEventListener("click", function() {
    if (!myLicense || myLicense === "Wczytywanie...") return;

    const el = document.createElement('textarea');
    el.value = myLicense;
    document.body.appendChild(el);
    el.select();
    document.execCommand('copy');
    document.body.removeChild(el);

    const originalText = this.innerText;
    this.innerText = "SKOPIOWANO!";
    setTimeout(() => {
        this.innerText = originalText;
    }, 1200);
});

// Przełączanie zakładek
document.getElementById("tab-my-vehicles-btn").addEventListener("click", function() {
    switchTab("my-vehicles");
});

document.getElementById("tab-admin-btn").addEventListener("click", function() {
    switchTab("admin");
});

function switchTab(tabName) {
    const myBtn = document.getElementById("tab-my-vehicles-btn");
    const adminBtn = document.getElementById("tab-admin-btn");
    const myView = document.getElementById("view-my-vehicles");
    const adminView = document.getElementById("view-admin");
    const pageTitle = document.getElementById("page-title");

    if (tabName === "my-vehicles") {
        myBtn.classList.add("active");
        adminBtn.classList.remove("active");
        myView.classList.remove("hidden");
        adminView.classList.add("hidden");
        pageTitle.innerText = "Moje Pojazdy Limitowane";
    } else if (tabName === "admin") {
        adminBtn.classList.add("active");
        myBtn.classList.remove("active");
        adminView.classList.remove("hidden");
        myView.classList.add("hidden");
        pageTitle.innerText = "Zarządzanie Limittkami";
    }
}

// Zamykanie
document.getElementById("close-btn").addEventListener("click", closeUI);
document.addEventListener("keyup", function(event) {
    if (event.key === "Escape") closeUI();
});

function closeUI() {
    document.getElementById("app").classList.add("hidden");
    fetch(`https://${GetParentResourceName()}/closeUI`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({})
    });
}

// Akcje Admina
document.getElementById("admin-add-vehicle-btn").addEventListener("click", function() {
    const input = document.getElementById("admin-vehicle-input");
    const model = input.value.trim();

    if (model) {
        fetch(`https://${GetParentResourceName()}/addVehicle`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ model: model })
        });
        input.value = "";
    }
});

document.getElementById("admin-add-license-btn").addEventListener("click", function() {
    const select = document.getElementById("admin-vehicle-select");
    const input = document.getElementById("admin-license-input");
    const model = select.value;
    const license = input.value.trim();

    if (model && license) {
        fetch(`https://${GetParentResourceName()}/addLicense`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ model: model, license: license })
        });
        input.value = "";
    }
});

function renderUI() {
    renderMyVehicles();
    if (isAdmin) {
        renderAdminPanel();
    }
}

// Renderowanie listy pojazdów DLA GRACZA (tylko te, do których ma przypisaną licencję)
function renderMyVehicles() {
    const container = document.getElementById("my-vehicles-list");
    container.innerHTML = "";

    const models = Object.keys(currentVehicles);
    let count = 0;

    models.forEach(model => {
        const licenses = currentVehicles[model] || [];
        
        // Sprawdzamy wyłącznie czy licencja gracza znajduje się na liście (admin nie ma tu automatycznego forsujacego dostępu do wszystkich aut innych)
        const hasAccess = licenses.includes(myLicense);

        if (hasAccess) {
            count++;
            const card = document.createElement("div");
            card.className = "vehicle-card";
            card.style.cursor = "pointer";
            card.title = "Kliknij, aby zespawnować pojazd";
            card.innerHTML = `
                <div class="vehicle-icon">
                    <i class="fa-solid fa-car-side"></i>
                </div>
                <div class="vehicle-info">
                    <h4>${model.toUpperCase()}</h4>
                    <p>Kliknij, aby zespawnować</p>
                </div>
            `;

            // Obsługa kliknięcia w auto -> wywołanie spawnu
            card.addEventListener("click", function() {
                closeUI();
                fetch(`https://${GetParentResourceName()}/spawnVehicle`, {
                    method: "POST",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify({ model: model })
                });
            });

            container.appendChild(card);
        }
    });

    if (count === 0) {
        container.innerHTML = `<p style="color: var(--text-muted); font-size: 0.9rem;">Nie posiadasz dostępu do żadnych pojazdów limitowanych.</p>`;
    }
}

// Renderowanie opcji w panelu administratora
function renderAdminPanel() {
    const select = document.getElementById("admin-vehicle-select");
    const allList = document.getElementById("all-vehicles-list");
    
    select.innerHTML = "";
    allList.innerHTML = "";

    const models = Object.keys(currentVehicles);

    if (models.length === 0) {
        allList.innerHTML = `<p style="color: var(--text-muted); font-size: 0.85rem;">Brak zarejestrowanych pojazdów.</p>`;
        return;
    }

    models.forEach(model => {
        const option = document.createElement("option");
        option.value = model;
        option.text = model.toUpperCase();
        select.appendChild(option);

        const row = document.createElement("div");
        row.className = "admin-vehicle-row";

        const header = document.createElement("div");
        header.className = "admin-vehicle-header";
        header.innerText = model.toUpperCase();
        row.appendChild(header);

        const licList = document.createElement("div");
        licList.className = "license-list";

        const licenses = currentVehicles[model] || [];

        if (licenses.length === 0) {
            licList.innerHTML = `<span style="color: var(--text-muted); font-size: 0.75rem;">Brak przypisanych licencji</span>`;
        } else {
            licenses.forEach(lic => {
                const item = document.createElement("div");
                item.className = "license-item";
                item.innerHTML = `
                    <span>${lic}</span>
                    <button class="btn-del" onclick="removeLic('${model}', '${lic}')"><i class="fa-solid fa-trash"></i></button>
                `;
                licList.appendChild(item);
            });
        }

        row.appendChild(licList);
        allList.appendChild(row);
    });
}

function removeLic(model, license) {
    fetch(`https://${GetParentResourceName()}/removeLicense`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ model: model, license: license })
    });
}