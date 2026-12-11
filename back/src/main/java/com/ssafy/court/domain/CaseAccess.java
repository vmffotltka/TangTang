package com.ssafy.court.domain;

import java.time.LocalDateTime;
import com.fasterxml.jackson.annotation.JsonIgnore;
import lombok.Data;

/** One credential per party. Never serialize the PIN hash or failure counter. */
@Data
public class CaseAccess {
    private String entryNumber;
    private long caseId;
    private long memberId;
    private String side;
    @JsonIgnore private String pinHash;
    @JsonIgnore private int failedAttempts;
    @JsonIgnore private LocalDateTime lockedUntil;
}
