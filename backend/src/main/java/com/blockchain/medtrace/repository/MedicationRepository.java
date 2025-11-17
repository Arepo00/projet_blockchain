package com.blockchain.medtrace.repository;

import com.blockchain.medtrace.model.Medication;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface MedicationRepository extends JpaRepository<Medication, Long> {
    Optional<Medication> findByMedId(String medId);
}
