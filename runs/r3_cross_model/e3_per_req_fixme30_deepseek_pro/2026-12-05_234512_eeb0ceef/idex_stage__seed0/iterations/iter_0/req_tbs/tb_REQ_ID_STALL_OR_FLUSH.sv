`timescale 1ns / 1ps

module tb_REQ_ID_STALL_OR_FLUSH;

    // DUT signals
    logic        clock;
    logic        reset;
    logic        ID_Flush;
    logic        ID_Stall;
    logic        EX_Stall;
    logic        ID_Link;
    logic        ID_RegDst;
    logic        ID_ALUSrcImm;
    logic [4:0]  ID_ALUOp;
    logic        ID_Movn;
    logic        ID_Movz;
    logic        ID_LLSC;
    logic        ID_MemRead;
    logic        ID_MemWrite;
    logic        ID_MemByte;
    logic        ID_MemHalf;
    logic        ID_MemSignExtend;
    logic        ID_Left;
    logic        ID_Right;
    logic        ID_RegWrite;
    logic        ID_MemtoReg;
    logic        ID_ReverseEndian;
    logic [4:0]  ID_Rs;
    logic [4:0]  ID_Rt;
    logic        ID_WantRsByEX;
    logic        ID_NeedRsByEX;
    logic        ID_WantRtByEX;
    logic        ID_NeedRtByEX;
    logic        ID_KernelMode;
    logic [31:0] ID_RestartPC;
    logic        ID_IsBDS;
    logic        ID_Trap;
    logic        ID_TrapCond;
    logic        ID_EX_CanErr;
    logic        ID_M_CanErr;
    logic [31:0] ID_ReadData1;
    logic [31:0] ID_ReadData2;
    logic [16:0] ID_SignExtImm;

    // DUT outputs
    logic        EX_Link;
    logic [1:0]  EX_LinkRegDst;
    logic        EX_ALUSrcImm;
    logic [4:0]  EX_ALUOp;
    logic        EX_Movn;
    logic        EX_Movz;
    logic        EX_LLSC;
    logic        EX_MemRead;
    logic        EX_MemWrite;
    logic        EX_MemByte;
    logic        EX_MemHalf;
    logic        EX_MemSignExtend;
    logic        EX_Left;
    logic        EX_Right;
    logic        EX_RegWrite;
    logic        EX_MemtoReg;
    logic        EX_ReverseEndian;
    logic [4:0]  EX_Rs;
    logic [4:0]  EX_Rt;
    logic        EX_WantRsByEX;
    logic        EX_NeedRsByEX;
    logic        EX_WantRtByEX;
    logic        EX_NeedRtByEX;
    logic        EX_KernelMode;
    logic [31:0] EX_RestartPC;
    logic        EX_IsBDS;
    logic        EX_Trap;
    logic        EX_TrapCond;
    logic        EX_EX_CanErr;
    logic        EX_M_CanErr;
    logic [31:0] EX_ReadData1;
    logic [31:0] EX_ReadData2;
    logic [31:0] EX_SignExtImm;
    logic [4:0]  EX_Rd;
    logic [4:0]  EX_Shamt;

    // DUT instantiation
    IDEX_Stage dut (
        .clock          (clock),
        .reset          (reset),
        .ID_Flush       (ID_Flush),
        .ID_Stall       (ID_Stall),
        .EX_Stall       (EX_Stall),
        .ID_Link        (ID_Link),
        .ID_RegDst      (ID_RegDst),
        .ID_ALUSrcImm   (ID_ALUSrcImm),
        .ID_ALUOp       (ID_ALUOp),
        .ID_Movn        (ID_Movn),
        .ID_Movz        (ID_Movz),
        .ID_LLSC        (ID_LLSC),
        .ID_MemRead     (ID_MemRead),
        .ID_MemWrite    (ID_MemWrite),
        .ID_MemByte     (ID_MemByte),
        .ID_MemHalf     (ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left        (ID_Left),
        .ID_Right       (ID_Right),
        .ID_RegWrite    (ID_RegWrite),
        .ID_MemtoReg    (ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs          (ID_Rs),
        .ID_Rt          (ID_Rt),
        .ID_WantRsByEX  (ID_WantRsByEX),
        .ID_NeedRsByEX  (ID_NeedRsByEX),
        .ID_WantRtByEX  (ID_WantRtByEX),
        .ID_NeedRtByEX  (ID_NeedRtByEX),
        .ID_KernelMode  (ID_KernelMode),
        .ID_RestartPC   (ID_RestartPC),
        .ID_IsBDS       (ID_IsBDS),
        .ID_Trap        (ID_Trap),
        .ID_TrapCond    (ID_TrapCond),
        .ID_EX_CanErr   (ID_EX_CanErr),
        .ID_M_CanErr    (ID_M_CanErr),
        .ID_ReadData1   (ID_ReadData1),
        .ID_ReadData2   (ID_ReadData2),
        .ID_SignExtImm  (ID_SignExtImm),
        .EX_Link        (EX_Link),
        .EX_LinkRegDst  (EX_LinkRegDst),
        .EX_ALUSrcImm   (EX_ALUSrcImm),
        .EX_ALUOp       (EX_ALUOp),
        .EX_Movn        (EX_Movn),
        .EX_Movz        (EX_Movz),
        .EX_LLSC        (EX_LLSC),
        .EX_MemRead     (EX_MemRead),
        .EX_MemWrite    (EX_MemWrite),
        .EX_MemByte     (EX_MemByte),
        .EX_MemHalf     (EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left        (EX_Left),
        .EX_Right       (EX_Right),
        .EX_RegWrite    (EX_RegWrite),
        .EX_MemtoReg    (EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs          (EX_Rs),
        .EX_Rt          (EX_Rt),
        .EX_WantRsByEX  (EX_WantRsByEX),
        .EX_NeedRsByEX  (EX_NeedRsByEX),
        .EX_WantRtByEX  (EX_WantRtByEX),
        .EX_NeedRtByEX  (EX_NeedRtByEX),
        .EX_KernelMode  (EX_KernelMode),
        .EX_RestartPC   (EX_RestartPC),
        .EX_IsBDS       (EX_IsBDS),
        .EX_Trap        (EX_Trap),
        .EX_TrapCond    (EX_TrapCond),
        .EX_EX_CanErr   (EX_EX_CanErr),
        .EX_M_CanErr    (EX_M_CanErr),
        .EX_ReadData1   (EX_ReadData1),
        .EX_ReadData2   (EX_ReadData2),
        .EX_SignExtImm  (EX_SignExtImm),
        .EX_Rd          (EX_Rd),
        .EX_Shamt       (EX_Shamt)
    );

    // Clock generation
    always #5 clock = ~clock;

    // Task to initialize all ID inputs to a known non-zero pattern
    task automatic init_id_inputs();
        ID_Link         = 1'b1;
        ID_RegDst       = 1'b1;
        ID_ALUSrcImm    = 1'b1;
        ID_ALUOp        = 5'h1F;
        ID_Movn         = 1'b1;
        ID_Movz         = 1'b1;
        ID_LLSC         = 1'b1;
        ID_MemRead      = 1'b1;
        ID_MemWrite     = 1'b1;
        ID_MemByte      = 1'b1;
        ID_MemHalf      = 1'b1;
        ID_MemSignExtend= 1'b1;
        ID_Left         = 1'b1;
        ID_Right        = 1'b1;
        ID_RegWrite     = 1'b1;
        ID_MemtoReg     = 1'b1;
        ID_ReverseEndian= 1'b1;
        ID_Rs           = 5'h1F;
        ID_Rt           = 5'h1E;
        ID_WantRsByEX   = 1'b1;
        ID_NeedRsByEX   = 1'b1;
        ID_WantRtByEX   = 1'b1;
        ID_NeedRtByEX   = 1'b1;
        ID_KernelMode   = 1'b1;
        ID_RestartPC    = 32'hDEADBEEF;
        ID_IsBDS        = 1'b1;
        ID_Trap         = 1'b1;
        ID_TrapCond     = 1'b1;
        ID_EX_CanErr    = 1'b1;
        ID_M_CanErr     = 1'b1;
        ID_ReadData1    = 32'hAAAA5555;
        ID_ReadData2    = 32'h5555AAAA;
        ID_SignExtImm   = 17'h1ABCD;
    endtask

    // Task to apply reset
    task automatic apply_reset();
        reset = 1'b1;
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);
    endtask

    // Task to check that the "cleared" group is zero
    task automatic check_cleared_group_zero(string scenario);
        if (EX_ALUOp != 5'h00)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_ALUOp should be 0, got %h", scenario, EX_ALUOp);
        if (EX_MemRead != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemRead should be 0, got %b", scenario, EX_MemRead);
        if (EX_MemWrite != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemWrite should be 0, got %b", scenario, EX_MemWrite);
        if (EX_MemByte != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemByte should be 0, got %b", scenario, EX_MemByte);
        if (EX_MemHalf != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemHalf should be 0, got %b", scenario, EX_MemHalf);
        if (EX_MemSignExtend != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemSignExtend should be 0, got %b", scenario, EX_MemSignExtend);
        if (EX_RegWrite != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_RegWrite should be 0, got %b", scenario, EX_RegWrite);
        if (EX_Trap != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Trap should be 0, got %b", scenario, EX_Trap);
        if (EX_TrapCond != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_TrapCond should be 0, got %b", scenario, EX_TrapCond);
        if (EX_EX_CanErr != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_EX_CanErr should be 0, got %b", scenario, EX_EX_CanErr);
        if (EX_M_CanErr != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_M_CanErr should be 0, got %b", scenario, EX_M_CanErr);
        if (EX_WantRsByEX != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_WantRsByEX should be 0, got %b", scenario, EX_WantRsByEX);
        if (EX_NeedRsByEX != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_NeedRsByEX should be 0, got %b", scenario, EX_NeedRsByEX);
        if (EX_WantRtByEX != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_WantRtByEX should be 0, got %b", scenario, EX_WantRtByEX);
        if (EX_NeedRtByEX != 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_NeedRtByEX should be 0, got %b", scenario, EX_NeedRtByEX);
    endtask

    // Task to check that the "non-cleared" group matches ID inputs
    task automatic check_non_cleared_group(string scenario);
        if (EX_Link !== ID_Link)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Link mismatch, expected %b got %b", scenario, ID_Link, EX_Link);
        if (EX_ALUSrcImm !== ID_ALUSrcImm)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_ALUSrcImm mismatch", scenario);
        if (EX_Movn !== ID_Movn)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Movn mismatch", scenario);
        if (EX_Movz !== ID_Movz)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Movz mismatch", scenario);
        if (EX_LLSC !== ID_LLSC)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_LLSC mismatch", scenario);
        if (EX_Left !== ID_Left)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Left mismatch", scenario);
        if (EX_Right !== ID_Right)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Right mismatch", scenario);
        if (EX_MemtoReg !== ID_MemtoReg)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_MemtoReg mismatch", scenario);
        if (EX_ReverseEndian !== ID_ReverseEndian)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_ReverseEndian mismatch", scenario);
        if (EX_Rs !== ID_Rs)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Rs mismatch", scenario);
        if (EX_Rt !== ID_Rt)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Rt mismatch", scenario);
        if (EX_KernelMode !== ID_KernelMode)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_KernelMode mismatch", scenario);
        if (EX_RestartPC !== ID_RestartPC)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_RestartPC mismatch", scenario);
        if (EX_IsBDS !== ID_IsBDS)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_IsBDS mismatch", scenario);
        if (EX_ReadData1 !== ID_ReadData1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_ReadData1 mismatch", scenario);
        if (EX_ReadData2 !== ID_ReadData2)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_ReadData2 mismatch", scenario);
        // EX_SignExtImm, EX_Rd, EX_Shamt are combinational, check them too
        // Expected sign extension: {{15{ID_SignExtImm[16]}}, ID_SignExtImm}
        logic [31:0] expected_signext;
        expected_signext = {{15{ID_SignExtImm[16]}}, ID_SignExtImm};
        if (EX_SignExtImm !== expected_signext)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_SignExtImm mismatch, expected %h got %h", scenario, expected_signext, EX_SignExtImm);
        // EX_Rd is ID_SignExtImm[15:11]
        if (EX_Rd !== ID_SignExtImm[15:11])
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Rd mismatch", scenario);
        // EX_Shamt is ID_SignExtImm[10:6]
        if (EX_Shamt !== ID_SignExtImm[10:6])
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_Shamt mismatch", scenario);
        // EX_LinkRegDst: derived from EX_Link and EX_RegDst
        // EX_RegDst is ID_RegDst (since not in cleared group)
        logic [1:0] expected_linkregdst;
        if (ID_Link)
            expected_linkregdst = 2'b10;
        else if (ID_RegDst)
            expected_linkregdst = 2'b01;
        else
            expected_linkregdst = 2'b00;
        if (EX_LinkRegDst !== expected_linkregdst)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %s: EX_LinkRegDst mismatch, expected %b got %b", scenario, expected_linkregdst, EX_LinkRegDst);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        ID_Flush = 1'b0;
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        init_id_inputs();

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Scenario 1: id_stall_active
        // ------------------------------------------------------------
        $display("Running: id_stall_active");
        init_id_inputs();
        ID_Stall = 1'b1;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        // After posedge, outputs should reflect: cleared group = 0, others = ID inputs
        check_cleared_group_zero("id_stall_active");
        check_non_cleared_group("id_stall_active");
        ID_Stall = 1'b0;

        // ------------------------------------------------------------
        // Scenario 2: id_flush_active
        // ------------------------------------------------------------
        $display("Running: id_flush_active");
        init_id_inputs();
        ID_Stall = 1'b0;
        ID_Flush = 1'b1;
        EX_Stall = 1'b0;
        @(posedge clock);
        check_cleared_group_zero("id_flush_active");
        check_non_cleared_group("id_flush_active");
        ID_Flush = 1'b0;

        // ------------------------------------------------------------
        // Scenario 3: id_stall_with_aluop
        // ------------------------------------------------------------
        $display("Running: id_stall_with_aluop");
        init_id_inputs();
        ID_ALUOp = 5'b10101; // specific ALUOp
        ID_Stall = 1'b1;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        check_cleared_group_zero("id_stall_with_aluop");
        check_non_cleared_group("id_stall_with_aluop");
        ID_Stall = 1'b0;

        // ------------------------------------------------------------
        // Scenario 4: id_flush_with_memread
        // ------------------------------------------------------------
        $display("Running: id_flush_with_memread");
        init_id_inputs();
        ID_MemRead = 1'b1;
        ID_Flush = 1'b1;
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        check_cleared_group_zero("id_flush_with_memread");
        check_non_cleared_group("id_flush_with_memread");
        ID_Flush = 1'b0;

        // ------------------------------------------------------------
        // Scenario 5: stall_with_register_write
        // ------------------------------------------------------------
        $display("Running: stall_with_register_write");
        init_id_inputs();
        ID_RegWrite = 1'b1;
        ID_Stall = 1'b1;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        check_cleared_group_zero("stall_with_register_write");
        check_non_cleared_group("stall_with_register_write");
        ID_Stall = 1'b0;

        // ------------------------------------------------------------
        // Scenario 6: flush_with_memory_write
        // ------------------------------------------------------------
        $display("Running: flush_with_memory_write");
        init_id_inputs();
        ID_MemWrite = 1'b1;
        ID_Flush = 1'b1;
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        check_cleared_group_zero("flush_with_memory_write");
        check_non_cleared_group("flush_with_memory_write");
        ID_Flush = 1'b0;

        // ------------------------------------------------------------
        // Additional corner: Ensure EX_Stall prevents update (stall overrides ID_Stall/Flush?)
        // The spec says: "When ID_Stall or ID_Flush is asserted (and reset and EX_Stall are not asserted)"
        // So if EX_Stall is asserted, the pipeline registers should NOT be updated (hold previous).
        // We'll verify that with EX_Stall=1, ID_Stall/Flush do not clear the group.
        // ------------------------------------------------------------
        $display("Running: ex_stall_prevents_clear");
        // First, load a known state without stall/flush
        init_id_inputs();
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        // Now assert EX_Stall and change ID inputs, also assert ID_Stall
        ID_Stall = 1'b1;
        EX_Stall = 1'b1;
        // Change ID inputs to something else
        ID_ALUOp = 5'b01010;
        ID_MemRead = 1'b0;
        @(posedge clock);
        // The outputs should remain the same as the previous cycle (not cleared, not updated)
        // We can check that the cleared group is NOT zero (it should retain previous values)
        // Actually, we need to know the previous values. Let's capture them.
        // For simplicity, we just check that EX_ALUOp is not the new ID_ALUOp and not zero.
        // But a robust check: we know previous init values were all 1's for cleared group.
        if (EX_ALUOp != 5'h1F)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ex_stall_prevents_clear: EX_ALUOp should hold previous value 5'h1F, got %h", EX_ALUOp);
        if (EX_MemRead != 1'b1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ex_stall_prevents_clear: EX_MemRead should hold previous value 1, got %b", EX_MemRead);
        // Clean up
        EX_Stall = 1'b0;
        ID_Stall = 1'b0;

        $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
        $finish;
    end

endmodule
