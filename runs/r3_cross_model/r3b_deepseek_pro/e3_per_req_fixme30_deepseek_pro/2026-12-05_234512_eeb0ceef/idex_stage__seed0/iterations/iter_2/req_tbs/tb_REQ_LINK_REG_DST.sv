// Testbench for REQ_LINK_REG_DST
// Verifies that EX_LinkRegDst is generated combinationally based on
// EX_Link and EX_RegDst.
// 2'b10 for link operations
// 2'b01 when rd field specifies the destination
// 2'b00 when rt field specifies the destination

`timescale 1ns / 1ps

module tb_REQ_LINK_REG_DST;

    // DUT signals
    reg         clock;
    reg         reset;
    reg         ID_Flush;
    reg         ID_Stall;
    reg         EX_Stall;
    reg         ID_Link;
    reg         ID_RegDst;
    reg         ID_ALUSrcImm;
    reg  [4:0]  ID_ALUOp;
    reg         ID_Movn;
    reg         ID_Movz;
    reg         ID_LLSC;
    reg         ID_MemRead;
    reg         ID_MemWrite;
    reg         ID_MemByte;
    reg         ID_MemHalf;
    reg         ID_MemSignExtend;
    reg         ID_Left;
    reg         ID_Right;
    reg         ID_RegWrite;
    reg         ID_MemtoReg;
    reg         ID_ReverseEndian;
    reg  [4:0]  ID_Rs;
    reg  [4:0]  ID_Rt;
    reg         ID_WantRsByEX;
    reg         ID_NeedRsByEX;
    reg         ID_WantRtByEX;
    reg         ID_NeedRtByEX;
    reg         ID_KernelMode;
    reg  [31:0] ID_RestartPC;
    reg         ID_IsBDS;
    reg         ID_Trap;
    reg         ID_TrapCond;
    reg         ID_EX_CanErr;
    reg         ID_M_CanErr;
    reg  [31:0] ID_ReadData1;
    reg  [31:0] ID_ReadData2;
    reg  [16:0] ID_SignExtImm;

    wire        EX_Link;
    wire [1:0]  EX_LinkRegDst;
    wire        EX_ALUSrcImm;
    wire [4:0]  EX_ALUOp;
    wire        EX_Movn;
    wire        EX_Movz;
    wire        EX_LLSC;
    wire        EX_MemRead;
    wire        EX_MemWrite;
    wire        EX_MemByte;
    wire        EX_MemHalf;
    wire        EX_MemSignExtend;
    wire        EX_Left;
    wire        EX_Right;
    wire        EX_RegWrite;
    wire        EX_MemtoReg;
    wire        EX_ReverseEndian;
    wire [4:0]  EX_Rs;
    wire [4:0]  EX_Rt;
    wire        EX_WantRsByEX;
    wire        EX_NeedRsByEX;
    wire        EX_WantRtByEX;
    wire        EX_NeedRtByEX;
    wire        EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire        EX_IsBDS;
    wire        EX_Trap;
    wire        EX_TrapCond;
    wire        EX_EX_CanErr;
    wire        EX_M_CanErr;
    wire [31:0] EX_ReadData1;
    wire [31:0] EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0]  EX_Rd;
    wire [4:0]  EX_Shamt;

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
        .ID_MemSignExtend (ID_MemSignExtend),
        .ID_Left        (ID_Left),
        .ID_Right       (ID_Right),
        .ID_RegWrite    (ID_RegWrite),
        .ID_MemtoReg    (ID_MemtoReg),
        .ID_ReverseEndian (ID_ReverseEndian),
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
        .EX_MemSignExtend (EX_MemSignExtend),
        .EX_Left        (EX_Left),
        .EX_Right       (EX_Right),
        .EX_RegWrite    (EX_RegWrite),
        .EX_MemtoReg    (EX_MemtoReg),
        .EX_ReverseEndian (EX_ReverseEndian),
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

    // Task to initialize all inputs to known state
    task automatic init_inputs();
        ID_Flush        = 1'b0;
        ID_Stall        = 1'b0;
        EX_Stall        = 1'b0;
        ID_Link         = 1'b0;
        ID_RegDst       = 1'b0;
        ID_ALUSrcImm    = 1'b0;
        ID_ALUOp        = 5'b0;
        ID_Movn         = 1'b0;
        ID_Movz         = 1'b0;
        ID_LLSC         = 1'b0;
        ID_MemRead      = 1'b0;
        ID_MemWrite     = 1'b0;
        ID_MemByte      = 1'b0;
        ID_MemHalf      = 1'b0;
        ID_MemSignExtend = 1'b0;
        ID_Left         = 1'b0;
        ID_Right        = 1'b0;
        ID_RegWrite     = 1'b0;
        ID_MemtoReg     = 1'b0;
        ID_ReverseEndian = 1'b0;
        ID_Rs           = 5'b0;
        ID_Rt           = 5'b0;
        ID_WantRsByEX   = 1'b0;
        ID_NeedRsByEX   = 1'b0;
        ID_WantRtByEX   = 1'b0;
        ID_NeedRtByEX   = 1'b0;
        ID_KernelMode   = 1'b0;
        ID_RestartPC    = 32'b0;
        ID_IsBDS        = 1'b0;
        ID_Trap         = 1'b0;
        ID_TrapCond     = 1'b0;
        ID_EX_CanErr    = 1'b0;
        ID_M_CanErr     = 1'b0;
        ID_ReadData1    = 32'b0;
        ID_ReadData2    = 32'b0;
        ID_SignExtImm   = 17'b0;
    endtask

    // Task to apply reset
    task automatic apply_reset();
        reset = 1'b1;
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);
    endtask

    // Task to drive inputs and wait one clock cycle
    task automatic drive_and_clock();
        @(posedge clock);
    endtask

    // Task to check EX_LinkRegDst combinationally
    // EX_LinkRegDst is derived combinationally from the registered
    // EX_Link and EX_RegDst outputs. We sample after a small delay
    // to allow combinational settling.
    task automatic check_link_reg_dst(
        input [1:0] expected,
        input string scenario
    );
        #1;
        if (EX_LinkRegDst !== expected) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Scenario '%s': Expected EX_LinkRegDst = %b, got %b",
                   scenario, expected, EX_LinkRegDst);
        end
    endtask

    // Task to set ID_Link and ID_RegDst, wait for them to propagate
    // through the pipeline register, then verify EX_LinkRegDst.
    task automatic test_combination(
        input        link_val,
        input        regdst_val,
        input [1:0]  expected_linkregdst,
        input string scenario
    );
        ID_Link   = link_val;
        ID_RegDst = regdst_val;
        drive_and_clock();
        check_link_reg_dst(expected_linkregdst, scenario);
    endtask

    // Main test sequence
    initial begin
        clock = 1'b0;
        init_inputs();
        apply_reset();

        // After reset, EX_Link and EX_RegDst should be 0
        // EX_LinkRegDst should be 2'b00 (rt destination)
        check_link_reg_dst(2'b00, "after_reset");

        // =============================================
        // Scenario: rt_destination
        // EX_Link = 0, EX_RegDst = 0 => EX_LinkRegDst = 2'b00
        // =============================================
        test_combination(1'b0, 1'b0, 2'b00, "rt_destination");

        // =============================================
        // Scenario: rd_destination
        // EX_Link = 0, EX_RegDst = 1 => EX_LinkRegDst = 2'b01
        // =============================================
        test_combination(1'b0, 1'b1, 2'b01, "rd_destination");

        // =============================================
        // Scenario: link_operation with EX_RegDst = 0
        // EX_Link = 1 => EX_LinkRegDst = 2'b10 (regardless of EX_RegDst)
        // =============================================
        test_combination(1'b1, 1'b0, 2'b10, "link_operation_regdst0");

        // =============================================
        // Scenario: link_operation with EX_RegDst = 1
        // EX_Link = 1 => EX_LinkRegDst = 2'b10 (regardless of EX_RegDst)
        // =============================================
        test_combination(1'b1, 1'b1, 2'b10, "link_operation_regdst1");

        // =============================================
        // Verify transitions between all states
        // =============================================

        // Transition: link_operation -> rt_destination
        test_combination(1'b0, 1'b0, 2'b00, "link_to_rt");

        // Transition: rt_destination -> rd_destination
        test_combination(1'b0, 1'b1, 2'b01, "rt_to_rd");

        // Transition: rd_destination -> link_operation
        test_combination(1'b1, 1'b0, 2'b10, "rd_to_link");

        // Transition: link_operation -> rd_destination
        test_combination(1'b0, 1'b1, 2'b01, "link_to_rd");

        // Transition: rd_destination -> rt_destination
        test_combination(1'b0, 1'b0, 2'b00, "rd_to_rt");

        // =============================================
        // Verify EX_LinkRegDst is combinational by checking
        // that it responds immediately after EX_Link and
        // EX_RegDst update. We test this by driving new
        // values and checking in the same cycle after
        // the registered outputs settle.
        // =============================================

        // Set up known state: rt_destination
        test_combination(1'b0, 1'b0, 2'b00, "combinational_rt_base");

        // Change to rd_destination and verify
        test_combination(1'b0, 1'b1, 2'b01, "combinational_rd");

        // Change to link_operation and verify
        test_combination(1'b1, 1'b0, 2'b10, "combinational_link");

        // =============================================
        // Test with EX_Stall: EX_Stall should cause the
        // pipeline registers to hold their values.
        // EX_LinkRegDst should reflect the held values.
        // =============================================

        // First set up a known state: rd_destination
        test_combination(1'b0, 1'b1, 2'b01, "ex_stall_setup");

        // Apply EX_Stall and change inputs
        // The pipeline registers should hold previous values
        EX_Stall  = 1'b1;
        ID_Link   = 1'b1;  // Should not propagate into pipeline register
        ID_RegDst = 1'b0;  // Should not propagate into pipeline register
        drive_and_clock();
        // EX_Link and EX_RegDst should still reflect previous values (0, 1)
        check_link_reg_dst(2'b01, "during_ex_stall");

        // Release EX_Stall; new values should propagate
        EX_Stall  = 1'b0;
        drive_and_clock();
        check_link_reg_dst(2'b10, "after_ex_stall_release");

        // =============================================
        // Test with ID_Flush: Flush should clear the
        // pipeline registers. EX_Link and EX_RegDst
        // should become 0, so EX_LinkRegDst = 2'b00.
        // =============================================

        // Set up known state: link_operation
        test_combination(1'b1, 1'b1, 2'b10, "flush_setup");

        // Apply ID_Flush
        ID_Flush  = 1'b1;
        ID_Link   = 1'b0;
        ID_RegDst = 1'b0;
        drive_and_clock();
        // After flush, registered outputs should be cleared
        check_link_reg_dst(2'b00, "after_flush");

        // Release flush
        ID_Flush  = 1'b0;
        drive_and_clock();

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_LINK_REG_DST]");
        $finish;
    end

endmodule
