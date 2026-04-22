# SmartCampus API - Room & Sensor Management System

**University of Westminster | 5COSC022W Client-Server Architectures Coursework**

A production-grade RESTful API built with JAX-RS (Jakarta REST) for managing smart campus infrastructure including room management, IoT sensor deployment, and real-time data collection.

## Quick Start

```bash
# Clone repository
git clone https://github.com/YOUR_USERNAME/SmartCampusAPI.git
cd SmartCampusAPI

# Build with Maven
mvn clean compile

# Run with embedded Jetty
mvn jetty:run
```

API will be available at: **http://localhost:8080/api/v1**

---

## Overview

Smart Campus API is a RESTful web service built with JAX-RS (Jakarta REST) for managing campus infrastructure:

- Room management with capacity tracking
- Sensor deployments (temperature, CO2, occupancy)
- Historical sensor readings with data consistency
- Comprehensive error handling

**Built with**: JAX-RS 3.1 (Jersey) | Java 11 | Maven | In-memory data structures (ConcurrentHashMap/ArrayList)

---

## Build & Run

### Prerequisites

- Java 11+
- Maven 3.8+

### Steps

```bash
# Clone
git clone https://github.com/ThimethZ03/SmartCampusAPI.git
cd SmartCampusAPI

# Build
mvn clean package

# Run
mvn jetty:run
```

Server starts at `http://localhost:8080`

### Alternative: Deploy to Tomcat

```bash
mvn clean install
cp target/smartcampus-api.war /path/to/tomcat/webapps/
```

---

## API Endpoints

| Method | Endpoint                            | Description                       |
| ------ | ----------------------------------- | --------------------------------- |
| GET    | /api/v1                             | API discovery with resource links |
| GET    | /api/v1/rooms                       | List all rooms                    |
| POST   | /api/v1/rooms                       | Create room                       |
| GET    | /api/v1/rooms/{roomId}              | Get room details                  |
| DELETE | /api/v1/rooms/{roomId}              | Delete room                       |
| GET    | /api/v1/sensors                     | List all sensors                  |
| GET    | /api/v1/sensors?type=CO2            | Filter sensors by type            |
| POST   | /api/v1/sensors                     | Register sensor                   |
| GET    | /api/v1/sensors/{sensorId}          | Get sensor details                |
| GET    | /api/v1/sensors/{sensorId}/readings | Get reading history               |
| POST   | /api/v1/sensors/{sensorId}/readings | Add new reading                   |

---

# Part 1: Service Architecture & Setup

## Application Configuration

The application is bootstrapped as a Maven WAR with Jersey 3.1.1 and Jakarta Servlet 5.0.

```java
@ApplicationPath("/api/v1")
public class SmartCampusApplication extends Application {
    public Set<Class<?>> getClasses() {
        // Registers resources, exception mappers, and filters
    }
}
```

The `@ApplicationPath("/api/v1")` annotation establishes the versioned API entry point.

---

## Resource Lifecycle & Data Synchronization

### Question

Explain the default lifecycle of a JAX-RS Resource class. Is a new instance instantiated for every incoming request, or does the runtime treat it as a singleton? Elaborate on how this impacts managing in-memory data structures to prevent data loss or race conditions.

### Answer

**Default Lifecycle: Request-Scoped**

By default, JAX-RS creates a **new resource instance for each HTTP request**. Each instance lives only during that request and is garbage collected afterward. This ensures:

1. **Thread Safety**: Each request thread operates on isolated state
2. **Statelessness**: No cross-request state persistence (RESTful principle)
3. **Memory Efficiency**: Instances disposed after use

**Singleton Alternative**

A singleton lifecycle could handle all requests with a single instance, but would require explicit synchronization since multiple threads access shared state concurrently. This is more complex to implement safely.

**Data Synchronization Strategy**

This implementation uses a **Singleton DataStore pattern** with thread-safe collections:

```java
public class DataStore {
    private static DataStore instance;
    private final Map<String, Room> rooms = new ConcurrentHashMap<>();
    private final Map<String, Sensor> sensors = new ConcurrentHashMap<>();
    private final Map<String, List<SensorReading>> sensorReadings = new ConcurrentHashMap<>();
}
```

**Why ConcurrentHashMap?**

- Segment-level locking (not full-object locking)
- Multiple threads read/write simultaneously
- Atomic operations: `putIfAbsent()`, `remove()`, `get()`
- Higher throughput than synchronized wrappers

**Example: Preventing Lost Updates**

```java
// WITHOUT proper synchronization (WRONG):
Thread A: sensorReadings.get(id).add(reading1);
Thread B: sensorReadings.get(id).add(reading2);
// Race condition: Reading might be lost

// WITH ConcurrentHashMap (CORRECT):
sensorReadings.computeIfAbsent(sensorId, k -> new ArrayList<>()).add(reading);
// Atomic operation: List exists before adding
```

**Conclusion**

Request-scoped resources + singleton DataStore + ConcurrentHashMap = thread-safe, high-throughput API that ensures data consistency when handling concurrent requests.

---

## Discovery Endpoint

**GET /api/v1** returns:

```json
{
  "apiName": "Smart Campus Sensor & Room Management API",
  "version": "1.0.0",
  "contact": {
    "name": "Hamed Hamzeh",
    "institution": "University of Westminster",
    "module": "5COSC022W"
  },
  "resources": {
    "rooms": "/api/v1/rooms",
    "sensors": "/api/v1/sensors",
    "sensorReadings": "/api/v1/sensors/{sensorId}/readings"
  },
  "documentation": {
    "statusCodes": "200, 201, 400, 403, 404, 409, 422, 500",
    "hateoas": "Resources include hypermedia links for navigation"
  }
}
```

---

## HATEOAS & Hypermedia Design

### Question

Why is "Hypermedia" (HATEOAS) considered a hallmark of advanced RESTful design? How does this benefit client developers compared to static documentation?

### Answer

**What is HATEOAS?**

HATEOAS (Hypermedia As The Engine Of Application State) means clients interact with an application entirely through hypermedia provided by the server. Rather than hardcoding URLs or relying on external documentation, clients discover available actions through links in responses.

**Benefits**

1. **Self-Documenting API**
   - No external documentation required
   - Reduces client-side brittleness from outdated docs
   - API teaches itself through responses

2. **Loose Coupling**
   - Clients don't hardcode URLs
   - API can change URL structure without breaking clients
   - Servers remain independent from client implementations

3. **Discoverability**
   - New endpoints added without breaking existing clients
   - Links can be conditional based on resource state

   ```json
   Status: ACTIVE → includes "addReading" link
   Status: MAINTENANCE → link missing, preventing invalid operations
   ```

4. **Error Recovery**

   ```json
   {
     "id": "SENSOR-001",
     "status": "MAINTENANCE",
     "links": {
       "self": "/api/v1/sensors/SENSOR-001"
     }
   }

   Client can check if links exist before attempting operations
   ```

**Comparison: With vs Without Hypermedia**

```
WITHOUT Hypermedia:
- Doc says: "POST /api/rooms"
- 6 months later: API changes to "POST /api/v2/buildings"
- Client still sends to old endpoint → 404

WITH Hypermedia:
- GET /api/v1 returns: "rooms": "/api/v1/rooms"
- Client always follows links → automatically updated
```

**Conclusion**: This makes the API self-documenting, as clients can dynamically discover available actions without relying on external documentation.

---

# Part 2: Room Management

## Room Resource Implementation

Implements complete CRUD operations:

- **GET /api/v1/rooms** - List all rooms
- **POST /api/v1/rooms** - Create new room
- **GET /api/v1/rooms/{roomId}** - Get room details
- **DELETE /api/v1/rooms/{roomId}** - Delete room

---

## Response Payload Analysis: Full Objects vs IDs

### Understanding Payload Tradeoffs

When listing rooms, the API must decide: return full room objects or only IDs?

**Option 1: Return Only IDs**

```json
{
  "total": 3,
  "data": ["LIB-301", "LAB-102", "CONF-501"]
}
```

- **Payload Size**: ~10-20 bytes per room
- **Network Time**: 1000 rooms ≈ 20 KB, ~5ms @ 4Mbps
- **Bandwidth**: Excellent for mobile/slow networks
- **Downside**: Client must fetch details separately (N+1 problem)

**Option 2: Return Full Objects** (This API's Approach)

```json
{
  "total": 3,
  "data": [
    {"id": "LIB-301", "name": "Library Quiet Study", "capacity": 25, "sensorIds": [...]},
    {"id": "LAB-102", "name": "Computer Lab", "capacity": 50, "sensorIds": [...]},
    {"id": "CONF-501", "name": "Conference Room", "capacity": 100, "sensorIds": [...]}
  ]
}
```

- **Payload Size**: ~150-300 bytes per room
- **Network Time**: 1000 rooms ≈ 250+ KB, ~50ms @ 4Mbps
- **Bandwidth**: Higher overhead but single request
- **Upside**: Client has complete data immediately, no additional roundtrips

**This API's Design Decision**

This implementation returns **full room objects** for these reasons:

1. **Single Request Satisfaction**: Client gets complete data in one call
2. **Reduced Latency**: One round-trip vs N+1 queries
3. **Better UX**: Immediate display of room information
4. **Simpler Client Logic**: No dependency chains for details
5. **Typical Dataset Size**: Campus has 100s of rooms (not millions), so bandwidth acceptable

**When to Use Each Approach:**

- **ID-Only**: Mobile clients, very large datasets (millions), metered connections
- **Full Objects**: Enterprise/local networks, reasonable datasets, low-latency requirements

---

## Room Deletion Safety Logic

Rooms cannot be deleted if they have active sensors assigned. Attempting to delete a room with active sensors returns HTTP 409 Conflict:

```json
{
  "status": 409,
  "error": "Conflict",
  "message": "Room 'LIB-301' cannot be deleted because it still has active sensors assigned to it.",
  "resourceId": "LIB-301"
}
```

---

## DELETE Idempotency

### Question

Is the DELETE operation idempotent? Describe what happens if the same DELETE request is sent multiple times.

### Answer

An operation is **idempotent** if multiple identical requests result in the **same final server state** as a single request.

**Scenario: DELETE /api/v1/rooms/LIB-301 (sent 3 times)**

**First Request:**

- Room exists: YES
- Has active sensors: NO
- Action: Delete room
- Response: 200 OK
- Server state: **Room DELETED**

**Second Request (identical):**

- Room exists: NO (already deleted)
- Response: 404 Not Found
- Server state: **Room remains DELETED** (unchanged)

**Third Request (identical):**

- Room exists: NO
- Response: 404 Not Found
- Server state: **Room remains DELETED** (unchanged)

**Analysis**

The operation **IS idempotent** because:

1. First request → Room deleted
2. Second request → Room still deleted (same final state)
3. Third request → Room still deleted (same final state)

Response codes differ (200, 404), but RFC 7231 defines idempotency by server state:

> "A request method is considered 'idempotent' if the intended effect on the server of multiple identical requests with that method is the same as the effect for a single such request."

**Conclusion**: DELETE is idempotent because calling it multiple times produces the same server state (room deleted).

---

# Part 3: Sensor Operations & Linking

## Sensor Integrity & Validation

When creating a sensor, the API validates that the referenced room exists:

```java
if (!dataStore.roomExists(sensor.getRoomId())) {
    throw new LinkedResourceNotFoundException("Room", sensor.getRoomId());
}
```

If the room doesn't exist, returns HTTP 422 Unprocessable Entity:

```json
{
  "status": 422,
  "error": "Unprocessable Entity",
  "message": "Referenced Room with ID 'ROOM-999' does not exist.",
  "resourceType": "Room",
  "resourceId": "ROOM-999"
}
```

---

## @Consumes Annotation & Content-Type

### Question

Explain @Consumes(MediaType.APPLICATION_JSON). What happens if a client sends data in a different format?

### Answer

```java
@POST
@Consumes(MediaType.APPLICATION_JSON)
public Response createSensor(Sensor sensor) { }
```

The `@Consumes` annotation specifies which media types the method accepts.

**If Client Sends text/plain:**

```bash
curl -X POST http://localhost:8080/api/v1/sensors \
  -H "Content-Type: text/plain" \
  -d "SENSOR-001,Temperature,ACTIVE"
```

**Server Response:**

```
HTTP/1.1 415 Unsupported Media Type

{
  "status": 415,
  "error": "Unsupported Media Type",
  "message": "Content-Type 'text/plain' is not supported. Expected 'application/json'"
}
```

**How JAX-RS Handles Mismatch**

1. Jersey container intercepts request
2. Reads `Content-Type` header
3. Compares with `@Consumes` directive
4. If mismatch → 415 response generated immediately
5. Method never invoked

**Why This Matters**

- Prevents deserialization errors
- Prevents XXE (XML External Entity) attacks
- Fails fast before attempting parsing

**Correct Usage:**

```bash
curl -X POST http://localhost:8080/api/v1/sensors \
  -H "Content-Type: application/json" \
  -d '{"id":"SENSOR-001","type":"Temperature","roomId":"LIB-301"}'

HTTP/1.1 201 Created
```

---

## Filtered Retrieval

### Dynamic Search with QueryParam

**GET /api/v1/sensors?type=CO2**

Supports optional filtering by sensor type using `@QueryParam`:

```java
@GET
public Response getAllSensors(@QueryParam("type") String type) {
    if (type != null && !type.trim().isEmpty()) {
        sensors = dataStore.getSensorsByType(type);
    } else {
        sensors = dataStore.getAllSensors();
    }
    // ...
}
```

---

## QueryParam vs PathParam for Filtering

### Question

Why is @QueryParam superior to PathParam (e.g., /sensors/type/CO2) for filtering?

### Answer

**QueryParam Approach** (Recommended):

```
/sensors?type=CO2
/sensors?type=Temperature&status=ACTIVE
/sensors?type=CO2&roomId=LIB-301
```

**PathParam Approach** (Anti-pattern):

```
/sensors/type/CO2
/sensors/status/ACTIVE
/sensors/type/CO2/status/ACTIVE
/sensors/roomId/LIB-301/type/CO2
```

**Why QueryParam is Superior**

1. **REST Semantics**
   - Path identifies resource: `/sensors` = sensors collection
   - Query parameters filter/search that resource
   - RFC 3986: "query component for additional identification"

2. **Composability**
   - Filters combined easily
   - Multiple filters without route explosion
   - Independent of each other

3. **Optionality**
   - Filters are optional by design
   - `/sensors` returns all results
   - No need for separate endpoints

4. **Scalability**

   ```
   PathParam requires exponential routes:
   /sensors/type/CO2
   /sensors/status/ACTIVE
   /sensors/type/CO2/status/ACTIVE
   /sensors/roomId/LIB-301/type/CO2

   QueryParam handles all combinations:
   One endpoint, many filter combinations
   ```

5. **Industry Standard**
   - Google, GitHub, Stripe APIs use this pattern
   - Developers expect this convention

**Conclusion**: QueryParam respects REST semantics, scales to multiple filters, and follows industry standards.

---

# Part 4: Deep Nesting with Sub-Resources

## Sub-Resource Locator Pattern

In **SensorResource.java**:

```java
@Path("/{sensorId}/readings")
public SensorReadingResource getSensorReadings(@PathParam("sensorId") String sensorId) {
    return new SensorReadingResource(sensorId);
}
```

This delegates nested resource handling to a separate **SensorReadingResource** class for `/api/v1/sensors/{sensorId}/readings`.

---

## Architectural Benefits of Sub-Resource Locator Pattern

### Question

Discuss architectural benefits of the Sub-Resource Locator pattern. How does delegating to separate classes help manage complexity?

### Answer

**1. Separation of Concerns**

Instead of one massive resource class handling all operations:

```java
// BAD: Everything in one class
@Path("/sensors")
public class SensorResource {
    // Handles 50+ different operations
    // 500+ lines of code
}

// GOOD: Separate classes by hierarchy level
@Path("/sensors/{sensorId}/readings")
public class SensorReadingResource {
    public Response getReadings() { }
    public Response addReading(SensorReading reading) { }
}
```

**2. Code Maintainability**

Each class focuses on one concern:

- SensorResource: 200 lines (sensor operations)
- SensorReadingResource: 150 lines (reading operations)

vs. Single 500+ line class doing everything.

**3. Context Propagation**

```java
public SensorReadingResource(String sensorId) {
    this.sensorId = sensorId;  // Passed by locator
}
```

No need for thread-local variables or request context manipulation.

**4. Reusability**

```java
@Path("/sensors/{sensorId}/readings")
public SensorReadingResource getSensorReadings(...) { }

// Could be reused:
@Path("/rooms/{roomId}/sensors/{sensorId}/readings")
public SensorReadingResource getRoomSensorReadings(...) {
    return new SensorReadingResource(sensorId);
}
```

**5. Parallel Development**

- Team A develops SensorResource
- Team B develops SensorReadingResource
- No merge conflicts, clear ownership, independent testing

**6. Testing Simplicity**

```java
@Test
public void testAddReading() {
    SensorReadingResource resource = new SensorReadingResource("TEMP-001");
    Response response = resource.addReading(new SensorReading(22.5));
    assertEquals(201, response.getStatus());
}
```

No need to mock entire SensorResource.

**Conclusion**: Sub-Resource Locator pattern reduces complexity by separating concerns, improving maintainability, enabling parallel development, and simplifying testing.

---

## Historical Data Management

**GET /api/v1/sensors/{sensorId}/readings** - Fetch reading history
**POST /api/v1/sensors/{sensorId}/readings** - Add new reading

When adding a reading, the sensor's `currentValue` is automatically updated for data consistency:

```java
SensorReading addedReading = dataStore.addReading(sensorId, reading);
dataStore.updateSensorCurrentValue(sensorId, reading.getValue());
```

---

# Part 5: Advanced Error Handling & Logging

## Exception Mapping

The API implements specific exception mappers for different error scenarios:

**409 Conflict - Room Not Empty**

```json
{
  "status": 409,
  "error": "Conflict",
  "message": "Room 'LIB-301' cannot be deleted because it still has active sensors assigned to it."
}
```

**422 Unprocessable Entity - Invalid Reference**

```json
{
  "status": 422,
  "error": "Unprocessable Entity",
  "message": "Referenced Room with ID 'ROOM-999' does not exist."
}
```

**403 Forbidden - Sensor Unavailable**

```json
{
  "status": 403,
  "error": "Forbidden",
  "message": "Sensor 'TEMP-002' is currently in 'MAINTENANCE' status and cannot accept new readings."
}
```

---

## HTTP 422 vs 404 Semantics

### Question

Why is HTTP 422 more semantically accurate than 404 when a referenced resource doesn't exist inside a JSON payload?

### Answer

**404 Not Found (WRONG):**

```
Definition: The origin server did not find current representation of target resource

Implies:
- "The /api/v1/sensors endpoint doesn't exist" ✗
- But the endpoint IS found ✓
```

**422 Unprocessable Entity (CORRECT):**

```
Definition: Server understands request format but unable to process contained instructions

Correctly signals:
- "The JSON was valid ✓"
- "The endpoint works ✓"
- "But semantic meaning is invalid ✓"
- "Referenced Room doesn't exist"
```

**When to Use Each:**

| Status | Scenario                                                      |
| ------ | ------------------------------------------------------------- |
| 400    | Malformed request (invalid JSON)                              |
| 404    | URI doesn't exist (GET /api/v1/nonexistent)                   |
| 409    | Conflict with current state (delete room with active sensors) |
| 422    | Semantic validation fails (room reference invalid)            |

**Conclusion**: HTTP 422 is semantically correct because the endpoint exists and request format is valid, but semantic content violates business rules.

---

## Global Exception Mapper & Security

The API implements a global exception mapper that logs errors internally without exposing stack traces:

```java
@Provider
public class GlobalExceptionMapper implements ExceptionMapper<Throwable> {
    @Override
    public Response toResponse(Throwable exception) {
        // Log internally with full details
        LOGGER.log(Level.SEVERE, "Unexpected error occurred", exception);

        // Return sanitized response
        Map<String, Object> errorResponse = new HashMap<>();
        errorResponse.put("status", 500);
        errorResponse.put("error", "Internal Server Error");
        errorResponse.put("message", "An unexpected error occurred. Please contact support.");
        errorResponse.put("errorId", System.nanoTime());

        return Response.status(500).entity(errorResponse).build();
    }
}
```

Returns HTTP 500 with NO stack trace exposure:

```json
{
  "status": 500,
  "error": "Internal Server Error",
  "message": "An unexpected error occurred. Please contact support.",
  "errorId": 1234567890
}
```

---

## Cybersecurity Risks of Stack Trace Exposure

### Question

From cybersecurity standpoint, explain risks of exposing internal Java stack traces to external API consumers. What information could attackers gather?

### Answer

**Information Disclosure Risks**

An exposed stack trace like:

```
java.lang.NullPointerException: Cannot read field "sensorId"
  at com.smartcampus.resources.SensorResource.getSensorById(SensorResource.java:145)
  at org.glassfish.jersey.server.ContainerRequest.readEntity(ContainerRequest.java:892)
```

Reveals:

**1. Framework & Version Intelligence**

```
- "org.glassfish.jersey" → Running Jersey framework
- "ContainerRequest.java:892" → Version hints
- Attacker searches: "Jersey 3.1.1 RCE vulnerability"
- Tests known exploits against API
```

**2. Source Code Structure**

```
- File location: "SensorResource.java"
- Line number: 145
- Method name: "getSensorById"
- Package structure: "com.smartcampus.resources"

Attacker knows:
- Exact code organization
- Can target specific lines
- Understands class hierarchy
```

**3. Library Versions**

```
- Java version
- Reflection mechanisms employed
- Third-party library versions
- Known vulnerabilities
```

**4. Data Structure Exposure**

```
"Cannot read field 'sensorId'"

Reveals:
- Data structures use "sensorId"
- Naming conventions
- Internal architecture
```

**Our Implementation: Secure Approach**

```java
@Provider
public class GlobalExceptionMapper implements ExceptionMapper<Throwable> {
    @Override
    public Response toResponse(Throwable exception) {
        // Log internally
        LOGGER.log(Level.SEVERE, "Unexpected error occurred", exception);

        // Return sanitized to client
        Map<String, Object> errorResponse = new HashMap<>();
        errorResponse.put("status", 500);
        errorResponse.put("error", "Internal Server Error");
        errorResponse.put("message", "An unexpected error occurred. Please contact support.");
        errorResponse.put("errorId", System.nanoTime());

        return Response.status(500).entity(errorResponse).build();
    }
}
```

**Benefits:**

- Stack trace logged internally (support team debugs)
- Client never sees sensitive info
- Error ID allows customer service to trace issue
- No information leakage to attackers

**Conclusion**: Stack traces enable attackers to identify frameworks, versions, vulnerabilities, and internal structure. Always log internally, return sanitized responses.

---

## Request & Response Logging

The logging filter implements both **ContainerRequestFilter** and **ContainerResponseFilter** for complete lifecycle tracking:

```java
@Provider
public class LoggingFilter implements ContainerRequestFilter, ContainerResponseFilter {
    private static final String REQUEST_START_TIME = "request-start-time";

    @Override
    public void filter(ContainerRequestContext requestContext) throws IOException {
        long startTime = System.currentTimeMillis();
        requestContext.setProperty(REQUEST_START_TIME, startTime);

        LOGGER.log(Level.INFO, String.format(
            "[REQUEST] Method: %s | URI: %s",
            requestContext.getMethod(),
            requestContext.getUriInfo().getRequestUri()
        ));
    }

    @Override
    public void filter(ContainerRequestContext requestContext,
                      ContainerResponseContext responseContext) throws IOException {
        long duration = System.currentTimeMillis() -
                       (long) requestContext.getProperty(REQUEST_START_TIME);

        LOGGER.log(Level.INFO, String.format(
            "[RESPONSE] Status: %d | Duration: %dms",
            responseContext.getStatus(),
            duration
        ));
    }
}
```

**Sample Output:**

```
INFO [REQUEST] Method: POST | URI: http://localhost:8080/api/v1/sensors
INFO [RESPONSE] Status: 201 | Duration: 45ms

INFO [REQUEST] Method: GET | URI: http://localhost:8080/api/v1/sensors?type=CO2
INFO [RESPONSE] Status: 200 | Duration: 12ms

INFO [REQUEST] Method: POST | URI: http://localhost:8080/api/v1/sensors/TEMP-001/readings
INFO [RESPONSE] Status: 403 | Duration: 5ms
```

---

## Filters vs Manual Logging

### Question

Why use JAX-RS filters for logging vs manually inserting Logger.info() in every resource method?

### Answer

**Manual Logging Approach (Anti-Pattern):**

```java
// REPEATED 50+ times
@GET
public Response getRoomById(@PathParam("roomId") String roomId) {
    LOGGER.log(Level.INFO, "GET /rooms/" + roomId);  // Noise

    Room room = dataStore.getRoom(roomId);           // Logic buried
    if (room == null) {
        LOGGER.log(Level.INFO, "Room not found");    // More noise
        return Response.status(404).build();
    }

    LOGGER.log(Level.INFO, "Room found");            // More noise
    return Response.ok(room).build();
}

// ... repeat for 50+ endpoints
```

**Problems:**

1. **Code Duplication**: Same logging repeated 50+ times
2. **Logic Obscured**: Real code buried in logging noise
3. **Maintenance Nightmare**: Change format → update 50+ locations
4. **Inconsistent Coverage**: Easy to miss methods
5. **No Request Correlation**: Hard to trace single request

**Filter-Based Approach (Best Practice):**

```java
@Provider
public class LoggingFilter implements ContainerRequestFilter, ContainerResponseFilter {
    @Override
    public void filter(ContainerRequestContext request) throws IOException {
        request.setProperty("request-start-time", System.currentTimeMillis());
        LOGGER.info(String.format("[REQUEST] %s %s",
            request.getMethod(),
            request.getUriInfo().getRequestUri()
        ));
    }

    @Override
    public void filter(ContainerRequestContext request,
                      ContainerResponseContext response) throws IOException {
        long duration = System.currentTimeMillis() -
                       (long) request.getProperty("request-start-time");

        LOGGER.info(String.format("[RESPONSE] Status: %d (%dms)",
            response.getStatus(), duration
        ));
    }
}
```

Resource methods become clean:

```java
@GET
public Response getRoomById(@PathParam("roomId") String roomId) {
    Room room = dataStore.getRoom(roomId);
    if (room == null) {
        return Response.status(404).build();
    }
    return Response.ok(room).build();
}
```

**Benefits:**

| Aspect                     | Manual            | Filter         |
| -------------------------- | ----------------- | -------------- |
| **Duplication**            | 50+ statements    | 1 filter class |
| **Consistency**            | Varies            | Automatic      |
| **Maintenance**            | Update 50+ places | Update 1 file  |
| **Code Clarity**           | Obscured          | Crystal clear  |
| **Performance Monitoring** | Manual            | Built-in       |
| **Request Correlation**    | Manual            | Automatic      |

1. **Single Point of Change**: Edit once, applies to all endpoints
2. **Business Logic Visibility**: Clear what methods do
3. **Automatic Coverage**: Every request logged consistently
4. **Performance Monitoring**: Duration tracking built-in
5. **Request Correlation**: Can trace single request through system

**Conclusion**: JAX-RS filters provide single point of maintenance, ensure consistent coverage, keep business logic clean, and enable advanced observability.

---

# Sample API Requests

## 1. Discovery

```bash
curl -X GET http://localhost:8080/api/v1 \
  -H "Accept: application/json"
```

## 2. List Rooms

```bash
curl -X GET http://localhost:8080/api/v1/rooms \
  -H "Accept: application/json"
```

## 3. Get Room

```bash
curl -X GET http://localhost:8080/api/v1/rooms/LIB-301 \
  -H "Accept: application/json"
```

## 4. Create Room

```bash
curl -X POST http://localhost:8080/api/v1/rooms \
  -H "Content-Type: application/json" \
  -d '{
    "id": "NEW-101",
    "name": "New Conference Room",
    "capacity": 75
  }'
```

## 5. List Sensors

```bash
curl -X GET http://localhost:8080/api/v1/sensors \
  -H "Accept: application/json"
```

## 6. Filter Sensors by Type

```bash
curl -X GET "http://localhost:8080/api/v1/sensors?type=Temperature" \
  -H "Accept: application/json"
```

## 7. Create Sensor

```bash
curl -X POST http://localhost:8080/api/v1/sensors \
  -H "Content-Type: application/json" \
  -d '{
    "id": "SENSOR-NEW",
    "type": "Temperature",
    "status": "ACTIVE",
    "currentValue": 23.5,
    "roomId": "LIB-301"
  }'
```

## 8. Get Reading History

```bash
curl -X GET http://localhost:8080/api/v1/sensors/TEMP-001/readings \
  -H "Accept: application/json"
```

## 9. Add Reading

```bash
curl -X POST http://localhost:8080/api/v1/sensors/TEMP-001/readings \
  -H "Content-Type: application/json" \
  -d '{"value": 24.2}'
```

## 10. Delete Room

```bash
curl -X DELETE http://localhost:8080/api/v1/rooms/CONF-501 \
  -H "Accept: application/json"
```

## 11. Invalid Sensor (Non-existent Room)

```bash
curl -X POST http://localhost:8080/api/v1/sensors \
  -H "Content-Type: application/json" \
  -d '{
    "id": "SENSOR-INVALID",
    "type": "CO2",
    "roomId": "ROOM-NONEXISTENT"
  }'
```

## 12. Maintenance Sensor Reading Attempt

```bash
curl -X POST http://localhost:8080/api/v1/sensors/TEMP-002/readings \
  -H "Content-Type: application/json" \
  -d '{"value": 20.5}'
```

---

## Limitations & Future Considerations

This implementation prioritizes simplicity and demonstrates core REST principles. Current limitations:

1. **In-Memory Storage**: Data is lost when the application restarts
2. **No Authentication/Authorization**: All endpoints are publicly accessible
3. **Not Horizontally Scalable**: In-memory storage can't be distributed across multiple server instances
4. **Single-Threaded Request Processing**: Jetty handles concurrency, but performance limits apply beyond a certain load

These limitations are acceptable for the current scope but would need addressing for production deployment at scale.

---

## Contact

Module Leader: Hamed Hamzeh  
Institution: University of Westminster  
Course: 5COSC022W - Client-Server Architectures
