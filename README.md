# Where Is My Bus 🚌

Where Is My Bus is an **Android-based bus tracking application** that helps passengers easily find buses, check routes, and view the approximate live location of buses. The system aims to improve public transport accessibility by providing real-time information about buses and routes.

---

## 📌 Project Overview

Passengers often face difficulty finding accurate bus information such as routes, timings, and current bus locations.  
This project provides an Android mobile application that allows users to:

- Find buses between locations
- View bus routes and stops
- Check estimated arrival times
- Track the current bus location
- Plan trips using multiple stops

The system is designed to make public transportation **more accessible, efficient, and user-friendly**.

---

## 🚀 Key Features

- 🚌 View available buses between source and destination  
- 📍 Track the approximate location of buses  
- 🗺️ View bus routes and stops  
- ⏱️ Check estimated time for bus arrival  
- 💰 View bus fare and trip details  
- 📊 Trip planner for multiple destinations  
- ⚡ Fast and simple Android interface

---

## 🧩 System Architecture

The project consists of **three main applications**:

### 1️⃣ Admin App
The admin manages the bus database.

Functions:
- Add new buses
- Add or update routes
- Manage bus stops
- Delete outdated information
- View all bus details

Admin Login is required to access the admin dashboard.

---

### 2️⃣ User App
The user application is for passengers.

Features:
- No login required
- Enter **source and destination**
- View available buses
- See the fastest and cheapest route
- Track bus location
- Trip planner with multiple stops
- View fare details

---

### 3️⃣ Driver App
Used by bus drivers or conductors to update bus location.

Features:
- Enter bus number
- GPS automatically captures current location
- Updates bus location in database
- Users receive updated bus position

---

## 🛠️ Technologies Used

- **Java**
- **Android Studio**
- **Android SDK**
- **GPS Location Services**
- **Google Maps API**
- **Firebase / Database**
- **Gradle Build System**

---

## 📂 Project Structure

```
where-is-my-bus
│
├── app/
│   ├── src/
│   ├── java/
│   ├── res/
│
├── gradle/
├── build.gradle
├── settings.gradle
└── README.md
```

---

## ⚙️ Installation

1 Clone the repository

```
git clone https://github.com/Hruthi06/where-is-my-bus.git
```

2 Open the project in **Android Studio**

3 Sync Gradle dependencies

4 Run the project on:

- Android Emulator  
or  
- Physical Android Device

---

## 📱 How It Works

1. Driver app sends the **bus GPS location** to the database.
2. The database updates the bus location.
3. The user app fetches the updated location.
4. Users can see the **approximate bus location and arrival time**.

---

## 🎯 Project Goal

The goal of this system is to **improve the public transport experience** by providing passengers with accurate and real-time bus information.

---

## 👨‍💻 Author

**Hruthik**

GitHub:  
https://github.com/Hruthi06

---

## 📄 License

This project is developed for **educational and learning purposes**.
