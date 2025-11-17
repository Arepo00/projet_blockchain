package com.blockchain.medtrace.repository;

import com.blockchain.medtrace.model.MedicationEvent;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface MedicationEventRepository extends JpaRepository<MedicationEvent, Long> {
    List<MedicationEvent> findByMedIdOrderByOccurredAtAsc(String medId);
}
