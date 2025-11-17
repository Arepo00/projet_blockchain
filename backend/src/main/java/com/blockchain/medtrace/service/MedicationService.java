package com.blockchain.medtrace.service;

import com.blockchain.medtrace.dto.AddMedicationRequest;
import com.blockchain.medtrace.dto.MedicationHistoryItem;
import com.blockchain.medtrace.dto.StatusUpdateRequest;
import com.blockchain.medtrace.dto.TransferRequest;
import com.blockchain.medtrace.model.Medication;
import com.blockchain.medtrace.model.MedicationEvent;
import com.blockchain.medtrace.repository.MedicationEventRepository;
import com.blockchain.medtrace.repository.MedicationRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;
import java.util.HexFormat;
import java.util.List;

@Service
public class MedicationService {

    private final MedicationRepository medicationRepository;
    private final MedicationEventRepository eventRepository;
    private final BlockchainClient blockchainClient;

    public MedicationService(MedicationRepository medicationRepository, MedicationEventRepository eventRepository,
                             BlockchainClient blockchainClient) {
        this.medicationRepository = medicationRepository;
        this.eventRepository = eventRepository;
        this.blockchainClient = blockchainClient;
    }

    @Transactional
    public Medication addMedication(AddMedicationRequest request) {
        medicationRepository.findByMedId(request.getMedId()).ifPresent(m -> {
            throw new IllegalArgumentException("Medication already registered");
        });

        Medication medication = new Medication(request.getMedId(), "stored", request.getOwner());
        medication.setPatientId(request.getPatientId());
        medication.setDetails(request.getDetails());
        blockchainClient.addDrug(request.getMedId()).ifPresent(medication::setHashData);
        Medication saved = medicationRepository.save(medication);

        MedicationEvent event = new MedicationEvent(saved.getMedId(), "ADD", null, saved.getOwner(), saved.getStatus());
        eventRepository.save(event);
        return saved;
    }

    @Transactional
    public Medication transferMedication(TransferRequest request) {
        Medication medication = medicationRepository.findByMedId(request.getMedId())
                .orElseThrow(() -> new IllegalArgumentException("Medication not found"));

        if (!medication.getOwner().equals(request.getFromOwner())) {
            throw new IllegalArgumentException("Transfer must originate from current owner");
        }

        medication.setOwner(request.getToOwner());
        blockchainClient.transferDrug(request.getMedId(), request.getToOwner())
                .ifPresent(medication::setHashData);
        Medication saved = medicationRepository.save(medication);

        MedicationEvent event = new MedicationEvent(saved.getMedId(), "TRANSFER", request.getFromOwner(), request.getToOwner(), saved.getStatus());
        eventRepository.save(event);
        return saved;
    }

    @Transactional
    public Medication updateStatus(StatusUpdateRequest request) {
        Medication medication = medicationRepository.findByMedId(request.getMedId())
                .orElseThrow(() -> new IllegalArgumentException("Medication not found"));

        if (!medication.getOwner().equals(request.getActor())) {
            throw new IllegalArgumentException("Only the current owner can update status");
        }

        medication.setStatus(request.getStatus());
        medication.setHashData(hashForMedication(medication));
        blockchainClient.updateStatus(request.getMedId(), request.getStatus())
                .ifPresent(medication::setHashData);

        Medication saved = medicationRepository.save(medication);
        MedicationEvent event = new MedicationEvent(saved.getMedId(), "STATUS", saved.getOwner(), saved.getOwner(), saved.getStatus());
        eventRepository.save(event);
        return saved;
    }

    public List<Medication> listMedications() {
        return medicationRepository.findAll();
    }

    public List<MedicationHistoryItem> history(String medId) {
        return eventRepository.findByMedIdOrderByOccurredAtAsc(medId)
                .stream()
                .map(event -> new MedicationHistoryItem(
                        event.getAction(),
                        event.getFromOwner(),
                        event.getToOwner(),
                        event.getStatus(),
                        event.getOccurredAt()
                ))
                .toList();
    }

    private String hashForMedication(Medication medication) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            String base = medication.getMedId() + ":" + medication.getOwner() + ":" + medication.getStatus() + ":" + Instant.now();
            byte[] hashed = digest.digest(base.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hashed);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException("SHA-256 not available", e);
        }
    }
}
