package com.blockchain.medtrace.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;
import org.web3j.protocol.Web3j;
import org.web3j.protocol.http.HttpService;

import java.io.IOException;
import java.util.Optional;

@Component
public class BlockchainClient {
    private static final Logger LOGGER = LoggerFactory.getLogger(BlockchainClient.class);
    private final Web3j web3j;

    public BlockchainClient() {
        this.web3j = Web3j.build(new HttpService("http://127.0.0.1:7545"));
    }

    public Optional<String> addDrug(String medId) {
        return pingChain("addDrug(" + medId + ")");
    }

    public Optional<String> transferDrug(String medId, String to) {
        return pingChain("transferDrug(" + medId + "," + to + ")");
    }

    public Optional<String> updateStatus(String medId, String status) {
        return pingChain("updateStatus(" + medId + "," + status + ")");
    }

    private Optional<String> pingChain(String action) {
        try {
            var clientVersion = web3j.web3ClientVersion().send();
            LOGGER.info("Blockchain reachable: {}", clientVersion.getWeb3ClientVersion());
            return Optional.of(action + "@" + System.currentTimeMillis());
        } catch (IOException e) {
            LOGGER.warn("Unable to reach blockchain node: {}", e.getMessage());
            return Optional.empty();
        }
    }
}
