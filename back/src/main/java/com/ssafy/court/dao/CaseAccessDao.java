package com.ssafy.court.dao;

import com.ssafy.court.domain.CaseAccess;
import org.apache.ibatis.annotations.*;

@Mapper
public interface CaseAccessDao {
    @Insert("""
        INSERT INTO case_access (entry_number, case_id, member_id, side, pin_hash)
        VALUES (#{entryNumber}, #{caseId}, #{memberId}, #{side}, #{pinHash})
        """)
    int insert(CaseAccess access);

    @Select("SELECT * FROM case_access WHERE entry_number = #{entryNumber}")
    CaseAccess find(String entryNumber);

    @Select("SELECT * FROM case_access WHERE entry_number = #{entryNumber} FOR UPDATE")
    CaseAccess lock(String entryNumber);

    @Select("SELECT * FROM case_access WHERE member_id = #{memberId}")
    CaseAccess findByMember(long memberId);

    @Update("""
        UPDATE case_access SET failed_attempts = #{failedAttempts}, locked_until = #{lockedUntil}
        WHERE entry_number = #{entryNumber}
        """)
    int updateAttempts(CaseAccess access);
}
