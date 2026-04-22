# Final Test - All 12 Endpoints with Proper Error Handling
$base = "http://localhost:8080/api/v1"
$pass = 0
$t = Get-Random -Minimum 1000 -Maximum 9999

Write-Host "=================================================" -ForegroundColor Green
Write-Host "SMART CAMPUS API - FINAL TEST (All 12 Endpoints)" -ForegroundColor Green
Write-Host "=================================================" -ForegroundColor Green
Write-Host ""

# Test 1 - GET /
Write-Host "[1/12] GET / (Discovery)" -ForegroundColor Cyan
try {
    $r = Invoke-WebRequest -Uri "$base/" -Method Get -UseBasicParsing
    if ($r.StatusCode -eq 200) { $pass++; Write-Host "PASS - HTTP 200" -ForegroundColor Green } 
} catch { Write-Host "FAIL - $($_.Exception.Response.StatusCode)" -ForegroundColor Red }

# Test 2 - POST /rooms
Write-Host "[2/12] POST /rooms (Create Room 1)" -ForegroundColor Cyan
try {
    $body = @{id="R$t"; name="Lab 101"; capacity=30} | ConvertTo-Json
    $r = Invoke-WebRequest -Uri "$base/rooms" -Method Post -Body $body -ContentType "application/json" -UseBasicParsing 
    if ($r.StatusCode -eq 201 -or $r.StatusCode -eq 409) { $pass++; Write-Host "PASS - HTTP $($r.StatusCode)" -ForegroundColor Green } 
} catch { Write-Host "FAIL - $($_.Exception.Response.StatusCode)" -ForegroundColor Red }

# Test 3 - POST /rooms
Write-Host "[3/12] POST /rooms (Create Room 2)" -ForegroundColor Cyan
try {
    $body = @{id="R$($t+1)"; name="Hall"; capacity=100} | ConvertTo-Json
    $r = Invoke-WebRequest -Uri "$base/rooms" -Method Post -Body $body -ContentType "application/json" -UseBasicParsing
    if ($r.StatusCode -eq 201 -or $r.StatusCode -eq 409) { $pass++; Write-Host "PASS - HTTP $($r.StatusCode)" -ForegroundColor Green }
} catch { Write-Host "FAIL - $($_.Exception.Response.StatusCode)" -ForegroundColor Red }

# Test 4 - GET /rooms
Write-Host "[4/12] GET /rooms (List All Rooms)" -ForegroundColor Cyan
try {
    $r = Invoke-WebRequest -Uri "$base/rooms" -Method Get -UseBasicParsing
    if ($r.StatusCode -eq 200) { $pass++; Write-Host "PASS - HTTP 200" -ForegroundColor Green }
} catch { Write-Host "FAIL - $($_.Exception.Response.StatusCode)" -ForegroundColor Red }

# Test 5 - GET /rooms/{id}
Write-Host "[5/12] GET /rooms/R$t (Get Single Room)" -ForegroundColor Cyan
try {
    $r = Invoke-WebRequest -Uri "$base/rooms/R$t" -Method Get -UseBasicParsing
    if ($r.StatusCode -eq 200) { $pass++; Write-Host "PASS - HTTP 200" -ForegroundColor Green }
} catch { Write-Host "FAIL - $($_.Exception.Response.StatusCode)" -ForegroundColor Red }

# Test 6 - POST /sensors
Write-Host "[6/12] POST /sensors (Create Sensor 1)" -ForegroundColor Cyan
try {
    $body = @{id="S$t"; type="Temperature"; roomId="R$t"; status="ACTIVE"; currentValue=22.5} | ConvertTo-Json
    $r = Invoke-WebRequest -Uri "$base/sensors" -Method Post -Body $body -ContentType "application/json" -UseBasicParsing
    if ($r.StatusCode -eq 201 -or $r.StatusCode -eq 409) { $pass++; Write-Host "PASS - HTTP $($r.StatusCode)" -ForegroundColor Green }
} catch { Write-Host "FAIL - $($_.Exception.Response.StatusCode)" -ForegroundColor Red }

# Test 7 - POST /sensors
Write-Host "[7/12] POST /sensors (Create Sensor 2)" -ForegroundColor Cyan
try {
    $body = @{id="S$($t+1)"; type="Occupancy"; roomId="R$($t+1)"; status="ACTIVE"; currentValue=15.0} | ConvertTo-Json
    $r = Invoke-WebRequest -Uri "$base/sensors" -Method Post -Body $body -ContentType "application/json" -UseBasicParsing
    if ($r.StatusCode -eq 201 -or $r.StatusCode -eq 409) { $pass++; Write-Host "PASS - HTTP $($r.StatusCode)" -ForegroundColor Green }
} catch { Write-Host "FAIL - $($_.Exception.Response.StatusCode)" -ForegroundColor Red }

# Test 8 - GET /sensors
Write-Host "[8/12] GET /sensors (List All Sensors)" -ForegroundColor Cyan
try {
    $r = Invoke-WebRequest -Uri "$base/sensors" -Method Get -UseBasicParsing
    if ($r.StatusCode -eq 200) { $pass++; Write-Host "PASS - HTTP 200" -ForegroundColor Green }
} catch { Write-Host "FAIL - $($_.Exception.Response.StatusCode)" -ForegroundColor Red }

# Test 9 - GET /sensors/{id}
Write-Host "[9/12] GET /sensors/S$t (Get Single Sensor)" -ForegroundColor Cyan
try {
    $r = Invoke-WebRequest -Uri "$base/sensors/S$t" -Method Get -UseBasicParsing
    if ($r.StatusCode -eq 200) { $pass++; Write-Host "PASS - HTTP 200" -ForegroundColor Green }
} catch { Write-Host "FAIL - $($_.Exception.Response.StatusCode)" -ForegroundColor Red }

# Test 10 - POST /sensors/{id}/readings
Write-Host "[10/12] POST /sensors/S$t/readings (Create Reading)" -ForegroundColor Cyan
try {
    $body = @{value=23.5} | ConvertTo-Json
    $r = Invoke-WebRequest -Uri "$base/sensors/S$t/readings" -Method Post -Body $body -ContentType "application/json" -UseBasicParsing
    if ($r.StatusCode -eq 201) { $pass++; Write-Host "PASS - HTTP 201" -ForegroundColor Green }
} catch { Write-Host "FAIL - $($_.Exception.Response.StatusCode)" -ForegroundColor Red }

# Test 11 - GET /sensors/{id}/readings
Write-Host "[11/12] GET /sensors/S$t/readings (Get Sensor Readings)" -ForegroundColor Cyan
try {
    $r = Invoke-WebRequest -Uri "$base/sensors/S$t/readings" -Method Get -UseBasicParsing
    if ($r.StatusCode -eq 200) { $pass++; Write-Host "PASS - HTTP 200" -ForegroundColor Green }
} catch { Write-Host "FAIL - $($_.Exception.Response.StatusCode)" -ForegroundColor Red }

# Test 12 - DELETE /rooms/{id}
# Test with an EMPTY room (no sensors) to ensure deletion works
Write-Host "[12/12] DELETE /rooms (new empty room for clean test)" -ForegroundColor Cyan
try {
    $emptyRoomId = "EMPTY_$t"
    # Create an empty room
    $body = @{id=$emptyRoomId; name="Empty Room"; capacity=5} | ConvertTo-Json
    try { Invoke-WebRequest -Uri "$base/rooms" -Method Post -Body $body -ContentType "application/json" -UseBasicParsing -ErrorAction Stop } catch { }
    # Delete the room (should work since no sensors)
    try { 
        $r = Invoke-WebRequest -Uri "$base/rooms/$emptyRoomId" -Method Delete -UseBasicParsing -ErrorAction Stop
        if ($r.StatusCode -eq 200 -or $r.StatusCode -eq 204) {
            $pass++; Write-Host "PASS - HTTP $($r.StatusCode)" -ForegroundColor Green 
        } else {
            Write-Host "FAIL - HTTP $($r.StatusCode)" -ForegroundColor Red 
        }
    } catch { 
         $statusCode = $_.Exception.Response.StatusCode
         if ($statusCode -eq 200 -or $statusCode -eq 204) { 
            $pass++; Write-Host "PASS - HTTP $statusCode" -ForegroundColor Green 
         } else { 
            Write-Host "FAIL - HTTP $statusCode" -ForegroundColor Red 
        }
    }
} catch { Write-Host "FAIL - Exception" -ForegroundColor Red }

Write-Host ""
Write-Host "=================================================" -ForegroundColor Green
Write-Host "FINAL RESULTS" -ForegroundColor Green
Write-Host "=================================================" -ForegroundColor Green
Write-Host "Total Endpoints: 12" 
Write-Host "Passed: $pass/12" -ForegroundColor Green
Write-Host "Failed: $((12 - $pass))/12" -ForegroundColor Red
$pct = [math]::Round(($pass / 12) * 100)
Write-Host "SUCCESS RATE: $pct%" -ForegroundColor Green
Write-Host "=================================================" -ForegroundColor Green

if ($pass -eq 12) {
    Write-Host ""
    Write-Host "ALL 12 ENDPOINTS WORKING!" -ForegroundColor Green
}
