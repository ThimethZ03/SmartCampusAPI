package com.smartcampus.resource;

import jakarta.ws.rs.GET;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;

/**
 * Test Resource
 *
 * Used ONLY for demonstration/testing purposes.
 * This endpoint intentionally throws a RuntimeException
 * to trigger the GlobalExceptionMapper.
 *
 * Purpose:
 * - Demonstrate HTTP 500 Internal Server Error
 * - Prove no stack trace is exposed to client
 * - Show secure error handling
 *
 * Endpoint:
 * GET /api/v1/test/error
 */
@Path("/api/v1/test")
@Produces(MediaType.APPLICATION_JSON)
public class TestResource {

    /**
     * GET /api/v1/test/error
     *
     * Simulates a server-side failure
     * This will be caught by GlobalExceptionMapper
     */
    @GET
    @Path("/error")
    public Response triggerError() {

        // Simulate unexpected server failure
        throw new RuntimeException("Simulated server crash");

        // Note: No return needed because exception stops execution
    }
}