package com.blockchain.medtrace.controller;

import com.blockchain.medtrace.dto.AddMedicationRequest;
import com.blockchain.medtrace.dto.MedicationHistoryItem;
import com.blockchain.medtrace.dto.StatusUpdateRequest;
import com.blockchain.medtrace.dto.TransferRequest;
import com.blockchain.medtrace.model.Medication;
import com.blockchain.medtrace.service.MedicationService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/medications")
@CrossOrigin(origins = "*")
public class MedicationController {

    private final MedicationService medicationService;

    public MedicationController(MedicationService medicationService) {
        this.medicationService = medicationService;
    }

    @PostMapping
    public ResponseEntity<Medication> addMedication(@Valid @RequestBody AddMedicationRequest request) {
        return ResponseEntity.ok(medicationService.addMedication(request));
    }

    @PostMapping("/transfer")
    public ResponseEntity<Medication> transferMedication(@Valid @RequestBody TransferRequest request) {
        return ResponseEntity.ok(medicationService.transferMedication(request));
    }

    @PostMapping("/status")
    public ResponseEntity<Medication> updateStatus(@Valid @RequestBody StatusUpdateRequest request) {
        return ResponseEntity.ok(medicationService.updateStatus(request));
    }

    @GetMapping
    public ResponseEntity<List<Medication>> listMedications() {
        return ResponseEntity.ok(medicationService.listMedications());
    }

    @GetMapping("/{medId}/history")
    public ResponseEntity<List<MedicationHistoryItem>> history(@PathVariable String medId) {
        return ResponseEntity.ok(medicationService.history(medId));
    }
}
