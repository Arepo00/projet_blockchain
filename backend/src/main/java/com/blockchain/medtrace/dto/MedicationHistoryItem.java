package com.blockchain.medtrace.dto;

import java.time.Instant;

public class MedicationHistoryItem {
    private String action;
    private String fromOwner;
    private String toOwner;
    private String status;
    private Instant occurredAt;

    public MedicationHistoryItem(String action, String fromOwner, String toOwner, String status, Instant occurredAt) {
        this.action = action;
        this.fromOwner = fromOwner;
        this.toOwner = toOwner;
        this.status = status;
        this.occurredAt = occurredAt;
    }

    public String getAction() {
        return action;
    }

    public String getFromOwner() {
        return fromOwner;
    }

    public String getToOwner() {
        return toOwner;
    }

    public String getStatus() {
        return status;
    }

    public Instant getOccurredAt() {
        return occurredAt;
    }
}
