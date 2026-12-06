// Testbench for REQ_SIGN_EXTEND_IMMEDIATE
// Verifies that the 17-bit sign-extended immediate value is correctly
// extended to 32 bits based on its sign bit (bit 16).

`timescale 1ns / 1ps

module tb_REQ_SIGN_EXTEND_IMMEDIATE;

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

    // Instantiate DUT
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

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to initialize all inputs to default inactive state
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

    // Task to drive a 17-bit immediate and check the sign-extended output
    // after one clock cycle (pipeline register update).
    task automatic check_sign_extend(input [16:0] imm_value, input [31:0] expected);
        // Drive the immediate on ID_SignExtImm
        ID_SignExtImm = imm_value;
        // Wait for positive clock edge to latch into pipeline register
        @(posedge clock);
        // After the edge, check the output
        if (EX_SignExtImm !== expected) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] For input 17'h%05h, expected 32'h%08h, got 32'h%08h",
                   imm_value, expected, EX_SignExtImm);
        end
    endtask

    // Main test sequence
    initial begin
        clock = 1'b0;
        init_inputs();
        apply_reset();

        // After reset, ensure EX_SignExtImm is zero (default state)
        if (EX_SignExtImm !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] After reset, expected EX_SignExtImm = 32'h00000000, got 32'h%08h",
                   EX_SignExtImm);
        end

        // =============================================
        // Test 1: Positive immediate (bit 16 = 0)
        // =============================================
        // Small positive value
        check_sign_extend(17'h00001, 32'h00000001);
        // Maximum positive value (all lower 16 bits set, bit 16 = 0)
        check_sign_extend(17'h0FFFF, 32'h0000FFFF);
        // Another positive value
        check_sign_extend(17'h01234, 32'h00001234);
        // Zero immediate
        check_sign_extend(17'h00000, 32'h00000000);

        // =============================================
        // Test 2: Negative immediate (bit 16 = 1)
        // =============================================
        // Small negative value (-1 in 17-bit two's complement)
        check_sign_extend(17'h1FFFF, 32'hFFFFFFFF);
        // Negative value with some lower bits clear
        check_sign_extend(17'h10000, 32'hFFFF0000);
        // Another negative value
        check_sign_extend(17'h1ABCD, 32'hFFFFABCD);
        // Most negative value (bit 16 = 1, all others 0)
        check_sign_extend(17'h10000, 32'hFFFF0000);
        // Negative value with mixed bits
        check_sign_extend(17'h15555, 32'hFFFF5555);

        // =============================================
        // Test 3: Zero immediate (already covered above, but explicit)
        // =============================================
        check_sign_extend(17'h00000, 32'h00000000);

        // =============================================
        // Test 4: Edge cases
        // =============================================
        // Transition from positive to negative
        check_sign_extend(17'h00001, 32'h00000001);
        check_sign_extend(17'h1FFFF, 32'hFFFFFFFF);

        // All ones (negative)
        check_sign_extend(17'h1FFFF, 32'hFFFFFFFF);

        // All zeros (positive)
        check_sign_extend(17'h00000, 32'h00000000);

        // =============================================
        // Test 5: Verify stall does not affect sign extension
        // =============================================
        // Drive a value, then stall
        ID_SignExtImm = 17'h01234;
        @(posedge clock);
        // Now assert EX_Stall and change ID_SignExtImm
        EX_Stall = 1'b1;
        ID_SignExtImm = 17'h1ABCD;
        @(posedge clock);
        // During stall, output should retain previous value
        if (EX_SignExtImm !== 32'h00001234) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] During EX_Stall, expected EX_SignExtImm = 32'h00001234, got 32'h%08h",
                   EX_SignExtImm);
        end
        // Release stall
        EX_Stall = 1'b0;
        @(posedge clock);
        // Now the new value should propagate
        if (EX_SignExtImm !== 32'hFFFFABCD) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] After EX_Stall release, expected EX_SignExtImm = 32'hFFFFABCD, got 32'h%08h",
                   EX_SignExtImm);
        end

        // =============================================
        // Test 6: Verify flush clears the immediate
        // =============================================
        ID_SignExtImm = 17'h05555;
        @(posedge clock);
        if (EX_SignExtImm !== 32'h00005555) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Before flush, expected EX_SignExtImm = 32'h00005555, got 32'h%08h",
                   EX_SignExtImm);
        end
        // Assert flush
        ID_Flush = 1'b1;
        ID_SignExtImm = 17'h00000; // Flush should zero out the output
        @(posedge clock);
        if (EX_SignExtImm !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] After ID_Flush, expected EX_SignExtImm = 32'h00000000, got 32'h%08h",
                   EX_SignExtImm);
        end
        ID_Flush = 1'b0;

        // =============================================
        // Test 7: Verify ID_Stall prevents update
        // =============================================
        ID_SignExtImm = 17'h01234;
        @(posedge clock);
        if (EX_SignExtImm !== 32'h00001234) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Before ID_Stall, expected EX_SignExtImm = 32'h00001234, got 32'h%08h",
                   EX_SignExtImm);
        end
        // Assert ID_Stall and change input
        ID_Stall = 1'b1;
        ID_SignExtImm = 17'h1FFFF;
        @(posedge clock);
        // Output should retain previous value
        if (EX_SignExtImm !== 32'h00001234) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] During ID_Stall, expected EX_SignExtImm = 32'h00001234, got 32'h%08h",
                   EX_SignExtImm);
        end
        ID_Stall = 1'b0;
        @(posedge clock);
        // Now update should occur
        if (EX_SignExtImm !== 32'hFFFFFFFF) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] After ID_Stall release, expected EX_SignExtImm = 32'hFFFFFFFF, got 32'h%08h",
                   EX_SignExtImm);
        end

        // All tests passed
        $display("PASS: [REQ_SIGN_EXTEND_IMMEDIATE]");
        $finish;
    end

endmodule
