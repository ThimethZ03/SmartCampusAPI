package com.smartcampus.config;

import com.fasterxml.jackson.jakarta.rs.json.JacksonJsonProvider;
import jakarta.ws.rs.core.Feature;
import jakarta.ws.rs.core.FeatureContext;
import jakarta.ws.rs.ext.Provider;

/**
 * Explicitly registers Jackson as the primary JSON provider
 * This takes priority over built-in JSON-B
 */
@Provider
public class JacksonConfiguration implements Feature {

    @Override
    public boolean configure(FeatureContext context) {
        // Register Jackson JSON provider with high priority
        context.register(JacksonJsonProvider.class, 20);
        return true;
    }
}
