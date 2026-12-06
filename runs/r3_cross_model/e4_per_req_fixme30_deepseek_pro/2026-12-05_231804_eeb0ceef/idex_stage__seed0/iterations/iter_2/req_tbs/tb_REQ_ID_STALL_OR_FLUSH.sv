// Testbench for REQ_ID_STALL_OR_FLUSH
// Verifies that ID_Stall or ID_Flush (with reset and EX_Stall deasserted)
// clears specific pipeline registers to zero while other signals still
// capture ID stage inputs.

`timescale 1ns / 1ps

module tb_REQ_ID_STALL_OR_FLUSH;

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
    initial begin
        clock = 1'b0;
        forever #5 clock = ~clock;
    end

    // Task to initialize all ID inputs to non-zero values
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

    // Task to apply reset and release it
    task automatic apply_reset();
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
    endtask

    // Task to check that the "cleared" signals are zero
    task automatic check_cleared_signals();
        if (EX_ALUOp !== 5'h00)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ALUOp should be 0, got %h", EX_ALUOp);
        if (EX_MemRead !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemRead should be 0, got %b", EX_MemRead);
        if (EX_MemWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemWrite should be 0, got %b", EX_MemWrite);
        if (EX_MemByte !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemByte should be 0, got %b", EX_MemByte);
        if (EX_MemHalf !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemHalf should be 0, got %b", EX_MemHalf);
        if (EX_MemSignExtend !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemSignExtend should be 0, got %b", EX_MemSignExtend);
        if (EX_RegWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_RegWrite should be 0, got %b", EX_RegWrite);
        if (EX_Trap !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Trap should be 0, got %b", EX_Trap);
        if (EX_TrapCond !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_TrapCond should be 0, got %b", EX_TrapCond);
        if (EX_EX_CanErr !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_EX_CanErr should be 0, got %b", EX_EX_CanErr);
        if (EX_M_CanErr !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_M_CanErr should be 0, got %b", EX_M_CanErr);
        if (EX_WantRsByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_WantRsByEX should be 0, got %b", EX_WantRsByEX);
        if (EX_NeedRsByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_NeedRsByEX should be 0, got %b", EX_NeedRsByEX);
        if (EX_WantRtByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_WantRtByEX should be 0, got %b", EX_WantRtByEX);
        if (EX_NeedRtByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_NeedRtByEX should be 0, got %b", EX_NeedRtByEX);
    endtask

    // Task to check that "other" signals still capture ID inputs
    task automatic check_other_signals_captured();
        if (EX_Link !== ID_Link)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Link mismatch: expected %b, got %b", ID_Link, EX_Link);
        if (EX_ALUSrcImm !== ID_ALUSrcImm)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ALUSrcImm mismatch: expected %b, got %b", ID_ALUSrcImm, EX_ALUSrcImm);
        if (EX_Movn !== ID_Movn)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Movn mismatch: expected %b, got %b", ID_Movn, EX_Movn);
        if (EX_Movz !== ID_Movz)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Movz mismatch: expected %b, got %b", ID_Movz, EX_Movz);
        if (EX_LLSC !== ID_LLSC)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_LLSC mismatch: expected %b, got %b", ID_LLSC, EX_LLSC);
        if (EX_Left !== ID_Left)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Left mismatch: expected %b, got %b", ID_Left, EX_Left);
        if (EX_Right !== ID_Right)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Right mismatch: expected %b, got %b", ID_Right, EX_Right);
        if (EX_MemtoReg !== ID_MemtoReg)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_MemtoReg mismatch: expected %b, got %b", ID_MemtoReg, EX_MemtoReg);
        if (EX_ReverseEndian !== ID_ReverseEndian)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReverseEndian mismatch: expected %b, got %b", ID_ReverseEndian, EX_ReverseEndian);
        if (EX_Rs !== ID_Rs)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Rs mismatch: expected %h, got %h", ID_Rs, EX_Rs);
        if (EX_Rt !== ID_Rt)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_Rt mismatch: expected %h, got %h", ID_Rt, EX_Rt);
        if (EX_KernelMode !== ID_KernelMode)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_KernelMode mismatch: expected %b, got %b", ID_KernelMode, EX_KernelMode);
        if (EX_RestartPC !== ID_RestartPC)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_RestartPC mismatch: expected %h, got %h", ID_RestartPC, EX_RestartPC);
        if (EX_IsBDS !== ID_IsBDS)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_IsBDS mismatch: expected %b, got %b", ID_IsBDS, EX_IsBDS);
        if (EX_ReadData1 !== ID_ReadData1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReadData1 mismatch: expected %h, got %h", ID_ReadData1, EX_ReadData1);
        if (EX_ReadData2 !== ID_ReadData2)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_ReadData2 mismatch: expected %h, got %h", ID_ReadData2, EX_ReadData2);
    endtask

    // Task to run a test scenario: drive non-zero inputs, then apply stall/flush
    task automatic run_test(
        input string test_name,
        input bit    use_stall,
        input bit    use_flush
    );
        // Set up unique non-zero ID inputs for this test
        init_id_inputs();
        // Ensure the signals that should be cleared are non-zero
        ID_ALUOp        = 5'h15;
        ID_MemRead      = 1'b1;
        ID_MemWrite     = 1'b1;
        ID_MemByte      = 1'b1;
        ID_MemHalf      = 1'b1;
        ID_MemSignExtend= 1'b1;
        ID_RegWrite     = 1'b1;
        ID_Trap         = 1'b1;
        ID_TrapCond     = 1'b1;
        ID_EX_CanErr    = 1'b1;
        ID_M_CanErr     = 1'b1;
        ID_WantRsByEX   = 1'b1;
        ID_NeedRsByEX   = 1'b1;
        ID_WantRtByEX   = 1'b1;
        ID_NeedRtByEX   = 1'b1;

        // Apply reset first to put DUT in known state
        apply_reset();

        // First, run one normal cycle with these inputs to establish non-zero state
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(negedge clock);

        // Now apply the stall/flush condition
        ID_Stall = use_stall;
        ID_Flush = use_flush;
        @(negedge clock);

        // After the clock edge, check outputs
        check_cleared_signals();
        check_other_signals_captured();

        $display("PASS: [REQ_ID_STALL_OR_FLUSH] %s", test_name);
    endtask

    // Main test sequence
    initial begin
        // Initialize all control signals
        clock = 1'b0;
        reset = 1'b1;
        ID_Stall  = 1'b0;
        ID_Flush  = 1'b0;
        EX_Stall  = 1'b0;
        init_id_inputs();

        // Release reset
        repeat(2) @(negedge clock);
        reset = 1'b0;

        // Test 1: id_stall_active
        run_test("id_stall_active", 1'b1, 1'b0);

        // Test 2: id_flush_active
        run_test("id_flush_active", 1'b0, 1'b1);

        // Test 3: id_stall_with_aluop
        // Specifically set ALUOp to a non-zero value and verify it gets cleared
        init_id_inputs();
        ID_ALUOp = 5'h0A;
        ID_MemRead      = 1'b1;
        ID_MemWrite     = 1'b1;
        ID_MemByte      = 1'b1;
        ID_MemHalf      = 1'b1;
        ID_MemSignExtend= 1'b1;
        ID_RegWrite     = 1'b1;
        ID_Trap         = 1'b1;
        ID_TrapCond     = 1'b1;
        ID_EX_CanErr    = 1'b1;
        ID_M_CanErr     = 1'b1;
        ID_WantRsByEX   = 1'b1;
        ID_NeedRsByEX   = 1'b1;
        ID_WantRtByEX   = 1'b1;
        ID_NeedRtByEX   = 1'b1;
        apply_reset();
        // Run one normal cycle first
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(negedge clock);
        // Now apply stall
        ID_Stall = 1'b1;
        ID_Flush = 1'b0;
        @(negedge clock);
        if (EX_ALUOp !== 5'h00)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop: EX_ALUOp should be 0, got %h", EX_ALUOp);
        check_cleared_signals();
        check_other_signals_captured();
        $display("PASS: [REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop");

        // Test 4: id_flush_with_memread
        init_id_inputs();
        ID_MemRead = 1'b1;
        ID_ALUOp        = 5'h15;
        ID_MemWrite     = 1'b1;
        ID_MemByte      = 1'b1;
        ID_MemHalf      = 1'b1;
        ID_MemSignExtend= 1'b1;
        ID_RegWrite     = 1'b1;
        ID_Trap         = 1'b1;
        ID_TrapCond     = 1'b1;
        ID_EX_CanErr    = 1'b1;
        ID_M_CanErr     = 1'b1;
        ID_WantRsByEX   = 1'b1;
        ID_NeedRsByEX   = 1'b1;
        ID_WantRtByEX   = 1'b1;
        ID_NeedRtByEX   = 1'b1;
        apply_reset();
        // Run one normal cycle first
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(negedge clock);
        // Now apply flush
        ID_Stall = 1'b0;
        ID_Flush = 1'b1;
        @(negedge clock);
        if (EX_MemRead !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] id_flush_with_memread: EX_MemRead should be 0, got %b", EX_MemRead);
        check_cleared_signals();
        check_other_signals_captured();
        $display("PASS: [REQ_ID_STALL_OR_FLUSH] id_flush_with_memread");

        // Test 5: stall_with_register_write
        init_id_inputs();
        ID_RegWrite = 1'b1;
        ID_ALUOp        = 5'h15;
        ID_MemRead      = 1'b1;
        ID_MemWrite     = 1'b1;
        ID_MemByte      = 1'b1;
        ID_MemHalf      = 1'b1;
        ID_MemSignExtend= 1'b1;
        ID_Trap         = 1'b1;
        ID_TrapCond     = 1'b1;
        ID_EX_CanErr    = 1'b1;
        ID_M_CanErr     = 1'b1;
        ID_WantRsByEX   = 1'b1;
        ID_NeedRsByEX   = 1'b1;
        ID_WantRtByEX   = 1'b1;
        ID_NeedRtByEX   = 1'b1;
        apply_reset();
        // Run one normal cycle first
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(negedge clock);
        // Now apply stall
        ID_Stall = 1'b1;
        ID_Flush = 1'b0;
        @(negedge clock);
        if (EX_RegWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] stall_with_register_write: EX_RegWrite should be 0, got %b", EX_RegWrite);
        check_cleared_signals();
        check_other_signals_captured();
        $display("PASS: [REQ_ID_STALL_OR_FLUSH] stall_with_register_write");

        // Test 6: flush_with_memory_write
        init_id_inputs();
        ID_MemWrite = 1'b1;
        ID_ALUOp        = 5'h15;
        ID_MemRead      = 1'b1;
        ID_MemByte      = 1'b1;
        ID_MemHalf      = 1'b1;
        ID_MemSignExtend= 1'b1;
        ID_RegWrite     = 1'b1;
        ID_Trap         = 1'b1;
        ID_TrapCond     = 1'b1;
        ID_EX_CanErr    = 1'b1;
        ID_M_CanErr     = 1'b1;
        ID_WantRsByEX   = 1'b1;
        ID_NeedRsByEX   = 1'b1;
        ID_WantRtByEX   = 1'b1;
        ID_NeedRtByEX   = 1'b1;
        apply_reset();
        // Run one normal cycle first
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(negedge clock);
        // Now apply flush
        ID_Stall = 1'b0;
        ID_Flush = 1'b1;
        @(negedge clock);
        if (EX_MemWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write: EX_MemWrite should be 0, got %b", EX_MemWrite);
        check_cleared_signals();
        check_other_signals_captured();
        $display("PASS: [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write");

        // Additional corner: verify that when neither stall nor flush is asserted,
        // the cleared signals do propagate normally (i.e., they are not cleared).
        init_id_inputs();
        ID_ALUOp   = 5'h0F;
        ID_MemRead = 1'b1;
        ID_MemWrite= 1'b1;
        ID_RegWrite= 1'b1;
        apply_reset();
        ID_Stall = 1'b0;
        ID_Flush = 1'b0;
        EX_Stall = 1'b0;
        @(negedge clock);
        // These should NOT be cleared
        if (EX_ALUOp !== 5'h0F)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_cycle: EX_ALUOp should be 0F, got %h", EX_ALUOp);
        if (EX_MemRead !== 1'b1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_cycle: EX_MemRead should be 1, got %b", EX_MemRead);
        if (EX_MemWrite !== 1'b1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_cycle: EX_MemWrite should be 1, got %b", EX_MemWrite);
        if (EX_RegWrite !== 1'b1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] normal_cycle: EX_RegWrite should be 1, got %b", EX_RegWrite);
        $display("PASS: [REQ_ID_STALL_OR_FLUSH] normal_cycle_no_clear");

        $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
