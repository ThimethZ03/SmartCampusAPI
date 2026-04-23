# SmartCampus API - Room & Sensor Management System

**University of Westminster | 5COSC022W Client-Server Architectures Coursework**

A production-grade RESTful API built with JAX-RS (Java EE 8) for managing smart campus infrastructure including room management, IoT sensor deployment, and real-time data collection.

---

## Overview

Smart Campus API is a RESTful web service developed to simulate a campus environment where rooms, assigned sensors, and historical sensor readings are managed through HTTP endpoints. 

The API is implemented using **JAX-RS (Jersey)** and deployed on **Apache Tomcat 9** as a Maven Web Application. In line with the coursework requirements, the system uses **in-memory data structures only** (`ConcurrentHashMap` and `ArrayList`) and does not use any external database technology.

---

## Technology Stack

- **Java 11+**
- **Apache Maven**
- **Apache Tomcat 9** (Required for Java EE 8 / `javax.*` compatibility)
- **JAX-RS / Jersey 2.35** (`javax` namespace)
- **Jackson** (JSON Provider)

---

## Project Structure

```text
SmartCampusAPI/
├── pom.xml
├── README.md
└── src/
    └── main/
        ├── java/
        │   └── com/
        │       └── smartcampus/
        │           ├── SmartCampusApplication.java
        │           ├── config/
        │           │   └── JacksonConfiguration.java
        │           ├── exception/
        │           │   ├── LinkedResourceNotFoundException.java
        │           │   ├── RoomNotEmptyException.java
        │           │   └── SensorUnavailableException.java
        │           ├── filter/
        │           │   └── LoggingFilter.java
        │           ├── mapper/
        │           │   ├── GlobalExceptionMapper.java
        │           │   ├── JsonMappingExceptionMapper.java
        │           │   ├── JsonParseExceptionMapper.java
        │           │   ├── LinkedResourceMapper.java
        │           │   ├── RoomNotEmptyMapper.java
        │           │   └── SensorUnavailableMapper.java
        │           ├── model/
        │           │   ├── ApiResponse.java
        │           │   ├── Room.java
        │           │   ├── Sensor.java
        │           │   └── SensorReading.java
        │           ├── repository/
        │           │   └── DataStore.java
        │           └── resource/
        │               ├── DiscoveryResource.java
        │               ├── RoomResource.java
        │               ├── SensorReadingResource.java
        │               ├── SensorResource.java
        │               └── TestResource.java
        └── webapp/
            ├── META-INF/
            │   └── context.xml
            └── WEB-INF/
                └── web.xml
```

---

## API Design & Endpoints

The API follows strict RESTful design principles, with all endpoints available under the base URL: `http://localhost:8080/api/v1` *(assuming deployment to ROOT)*.

| Method | Endpoint                            | Description                       |
| ------ | ----------------------------------- | --------------------------------- |
| GET    | `/api/v1`                           | API discovery with resource links |
| GET    | `/api/v1/rooms`                     | List all rooms                    |
| POST   | `/api/v1/rooms`                     | Create a new room                 |
| GET    | `/api/v1/rooms/{roomId}`            | Get detailed room metadata        |
| DELETE | `/api/v1/rooms/{roomId}`            | Delete a room (if empty)          |
| GET    | `/api/v1/sensors`                   | List all sensors                  |
| GET    | `/api/v1/sensors?type=CO2`          | Filter sensors by type            |
| POST   | `/api/v1/sensors`                   | Register a new sensor             |
| GET    | `/api/v1/sensors/{sensorId}`        | Get specific sensor details       |
| GET    | `/api/v1/sensors/{sensorId}/readings`| Get sensor reading history        |
| POST   | `/api/v1/sensors/{sensorId}/readings`| Add a new reading to a sensor     |

---

## Key Features

- **HATEOAS Discovery Endpoint**: Dynamic API navigation from the root URL.
- **Deep Nesting**: Implementation of the Sub-Resource Locator pattern for sensor readings.
- **Data Consistency**: Automatic updates to a sensor's `currentValue` when a new reading is posted.
- **Thread Safety**: Built using `ConcurrentHashMap` to safely handle concurrent requests.
- **Global Logging**: Custom `ContainerRequestFilter` and `ContainerResponseFilter` tracking all requests and execution durations.

---

## Error Handling

The API includes custom exception mappers ensuring clients receive structured JSON error messages instead of raw Java stack traces.

| Status Code | Scenario |
| ----------- | -------- |
| **409 Conflict** | Attempting to delete a room that still has active sensors assigned to it. |
| **422 Unprocessable Entity** | Attempting to create a sensor with a `roomId` that does not exist in the system. |
| **403 Forbidden** | Attempting to post a new reading to a sensor currently in `MAINTENANCE` or `OFFLINE` status. |
| **500 Internal Server Error** | Unexpected runtime errors or malformed JSON syntax. |

---

## How to Build and Run the Project

### Prerequisites

Make sure the following are installed on your system:
- **Java 11** (or higher)
- **Apache Tomcat 9** (Crucial: Tomcat 10 will NOT work due to the `javax.*` packages used in this project)
- **Apache NetBeans**
- **Apache Maven**

### Step 1: Clone the repository
```bash
git clone [https://github.com/YOUR_USERNAME/SmartCampusAPI.git](https://github.com/YOUR_USERNAME/SmartCampusAPI.git)
cd SmartCampusAPI
```

### Step 2: Open the project in NetBeans
1. Open Apache NetBeans.
2. Select **File → Open Project**.
3. Navigate to and select the `SmartCampusAPI` project folder.

### Step 3: Configure Tomcat 9
1. In NetBeans, open the **Services** tab on the left panel.
2. Right-click **Servers** and select **Add Server**.
3. Choose **Apache Tomcat**, click Next, and browse to your downloaded Tomcat 9 directory.
4. Ensure the project is configured to run on this server (Right-click project -> Properties -> Run -> Set Server to Tomcat 9).

### Step 4: Build the project
In NetBeans:
- Right-click the project and select **Clean and Build**.

*(Alternatively, using Maven in the terminal: `mvn clean install`)*

### Step 5: Run the project
- Right-click the project in NetBeans and select **Run**.
- NetBeans will package the WAR file and deploy it to Tomcat automatically.

### Step 6: Access the API
Open your browser or Postman and navigate to:
```text
http://localhost:8080/api/v1
```

---

## Sample curl Commands

The following commands demonstrate successful interactions with the API. Execute them in order, as later requests depend on resources created earlier.

**1. Access the Discovery Endpoint**
```bash
curl -X GET http://localhost:8080/api/v1 \
  -H "Accept: application/json"
```

**2. Create a Room**
```bash
curl -X POST http://localhost:8080/api/v1/rooms \
  -H "Content-Type: application/json" \
  -d '{
    "id": "NEW-101",
    "name": "New Conference Room",
    "capacity": 75
  }'
```

**3. Retrieve All Rooms**
```bash
curl -X GET http://localhost:8080/api/v1/rooms \
  -H "Accept: application/json"
```

**4. Create a Sensor Linked to the Room**
```bash
curl -X POST http://localhost:8080/api/v1/sensors \
  -H "Content-Type: application/json" \
  -d '{
    "id": "SENSOR-NEW",
    "type": "Temperature",
    "status": "ACTIVE",
    "currentValue": 23.5,
    "roomId": "NEW-101"
  }'
```

**5. Retrieve Sensors Filtered by Type**
```bash
curl -X GET "http://localhost:8080/api/v1/sensors?type=Temperature" \
  -H "Accept: application/json"
```

**6. Add a Reading to the Sensor**
```bash
curl -X POST http://localhost:8080/api/v1/sensors/SENSOR-NEW/readings \
  -H "Content-Type: application/json" \
  -d '{"value": 24.2}'
```

**7. Retrieve Sensor Reading History**
```bash
curl -X GET http://localhost:8080/api/v1/sensors/SENSOR-NEW/readings \
  -H "Accept: application/json"
```

**8. Attempt to Delete Room with Active Sensors (Expect 409 Conflict)**
```bash
curl -X DELETE http://localhost:8080/api/v1/rooms/NEW-101 \
  -H "Accept: application/json"
```

**9. Test Invalid Sensor Reference (Expect 422 Unprocessable Entity)**
```bash
curl -X POST http://localhost:8080/api/v1/sensors \
  -H "Content-Type: application/json" \
  -d '{
    "id": "SENSOR-INVALID",
    "type": "CO2",
    "roomId": "ROOM-NONEXISTENT"
  }'
```

---

## Limitations

This implementation prioritizes simplicity and demonstrates core REST principles. Current limitations:
1. **In-Memory Storage**: All data is reset whenever the Tomcat server restarts.
2. **Authentication**: All endpoints are currently publicly accessible.