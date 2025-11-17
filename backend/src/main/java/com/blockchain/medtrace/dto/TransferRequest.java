package com.blockchain.medtrace.dto;

import jakarta.validation.constraints.NotBlank;

public class TransferRequest {
    @NotBlank
    private String medId;

    @NotBlank
    private String fromOwner;

    @NotBlank
    private String toOwner;

    public String getMedId() {
        return medId;
    }

    public void setMedId(String medId) {
        this.medId = medId;
    }

    public String getFromOwner() {
        return fromOwner;
    }

    public void setFromOwner(String fromOwner) {
        this.fromOwner = fromOwner;
    }

    public String getToOwner() {
        return toOwner;
    }

    public void setToOwner(String toOwner) {
        this.toOwner = toOwner;
    }
}
