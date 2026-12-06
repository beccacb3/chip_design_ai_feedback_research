// Testbench for REQ_LINK_REG_DST
// Verifies that EX_LinkRegDst is generated combinationally based on EX_Link and EX_RegDst.
// 2'b10 for link operations, 2'b01 when rd field specifies destination, 2'b00 when rt field specifies destination.
// EX_LinkRegDst is derived from the registered EX_Link and EX_RegDst, not directly from ID inputs.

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

    // Clock generation
    always #5 clock = ~clock;

    // Task to initialize all inputs to default values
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

    // Task to set ID_Link and ID_RegDst, wait for pipeline register update,
    // then check EX_LinkRegDst. EX_LinkRegDst is derived combinationally from
    // the registered EX_Link and EX_RegDst, so we must wait one clock cycle
    // after setting ID inputs before checking.
    task automatic check_link_reg_dst(
        input logic link_val,
        input logic regdst_val,
        input logic [1:0] expected_val,
        input string scenario_name
    );
        // Set inputs away from clock edge to avoid races
        @(negedge clock);
        ID_Link   = link_val;
        ID_RegDst = regdst_val;
        // Wait for positive edge so pipeline registers capture new values
        @(posedge clock);
        // Allow combinational propagation from registered EX_Link/EX_RegDst
        #1;
        if (EX_LinkRegDst !== expected_val) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Scenario '%s': Expected EX_LinkRegDst = %b, got %b (ID_Link=%b, ID_RegDst=%b, EX_Link=%b, EX_RegDst=%b)",
                   scenario_name, expected_val, EX_LinkRegDst, link_val, regdst_val, EX_Link, dut.EX_RegDst);
        end
    endtask

    // Main test sequence
    initial begin
        clock = 1'b0;
        reset = 1'b0;
        init_inputs();

        // Apply reset to initialize pipeline registers
        apply_reset();

        // After reset, EX_Link and EX_RegDst should be 0 (default from reset)
        // EX_LinkRegDst should be 2'b00 (rt destination)
        #1;
        if (EX_LinkRegDst !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] After reset: Expected EX_LinkRegDst = 2'b00, got %b", EX_LinkRegDst);
        end

        // Test scenario: rt_destination (ID_Link=0, ID_RegDst=0) -> 2'b00
        check_link_reg_dst(1'b0, 1'b0, 2'b00, "rt_destination");

        // Test scenario: rd_destination (ID_Link=0, ID_RegDst=1) -> 2'b01
        check_link_reg_dst(1'b0, 1'b1, 2'b01, "rd_destination");

        // Test scenario: link_operation (ID_Link=1, ID_RegDst=0) -> 2'b10
        check_link_reg_dst(1'b1, 1'b0, 2'b10, "link_operation (RegDst=0)");

        // Test scenario: link_operation with ID_RegDst=1 -> still 2'b10 (link overrides)
        check_link_reg_dst(1'b1, 1'b1, 2'b10, "link_operation (RegDst=1)");

        // Verify that EX_LinkRegDst is combinational from EX_Link and EX_RegDst.
        // After the previous test, EX_Link=1 and EX_RegDst=1 are registered,
        // so EX_LinkRegDst should be 2'b10. We check this without changing inputs.
        #1;
        if (EX_LinkRegDst !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Combinational hold check: Expected EX_LinkRegDst = 2'b10 from registered values, got %b (EX_Link=%b, EX_RegDst=%b)",
                   EX_LinkRegDst, EX_Link, dut.EX_RegDst);
        end

        // Now change to rt_destination and verify after one clock
        check_link_reg_dst(1'b0, 1'b0, 2'b00, "rt_destination_again");

        // Change to rd_destination and verify
        check_link_reg_dst(1'b0, 1'b1, 2'b01, "rd_destination_again");

        // Test with EX_Stall: EX_Stall prevents pipeline register update.
        // Set up link operation, let it register, then assert EX_Stall.
        @(negedge clock);
        ID_Link   = 1'b1;
        ID_RegDst = 1'b0;
        ID_Stall  = 1'b0;
        EX_Stall  = 1'b0;
        @(posedge clock);  // Register ID_Link=1, ID_RegDst=0
        #1;
        if (EX_LinkRegDst !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Pre-stall check: Expected EX_LinkRegDst = 2'b10, got %b", EX_LinkRegDst);
        end

        // Now assert EX_Stall and change ID inputs - registered values should hold
        @(negedge clock);
        EX_Stall  = 1'b1;
        ID_Link   = 1'b0;
        ID_RegDst = 1'b1;
        @(posedge clock);  // EX_Stall prevents update, EX_Link/EX_RegDst hold previous values
        #1;
        if (EX_LinkRegDst !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_Stall check: Expected EX_LinkRegDst = 2'b10 (stall holds previous), got %b", EX_LinkRegDst);
        end

        // Release EX_Stall and verify new values propagate
        @(negedge clock);
        EX_Stall  = 1'b0;
        @(posedge clock);  // Now ID_Link=0, ID_RegDst=1 should register
        #1;
        if (EX_LinkRegDst !== 2'b01) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Post-EX_Stall check: Expected EX_LinkRegDst = 2'b01, got %b", EX_LinkRegDst);
        end

        // Test with ID_Stall: ID_Stall prevents ID stage from presenting new values.
        // The pipeline registers still capture whatever is at the ID inputs.
        // Set up link operation, let it register, then assert ID_Stall.
        @(negedge clock);
        ID_Link   = 1'b1;
        ID_RegDst = 1'b0;
        ID_Stall  = 1'b0;
        EX_Stall  = 1'b0;
        @(posedge clock);  // Register ID_Link=1, ID_RegDst=0
        #1;
        if (EX_LinkRegDst !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Pre-ID_Stall check: Expected EX_LinkRegDst = 2'b10, got %b", EX_LinkRegDst);
        end

        // Now assert ID_Stall and change ID inputs.
        // With ID_Stall asserted, the ID stage should hold its outputs constant,
        // so the IDEX stage sees the previous ID values (ID_Link=1, ID_RegDst=0).
        // The pipeline registers (with EX_Stall=0) will capture these held values.
        @(negedge clock);
        ID_Stall  = 1'b1;
        ID_Link   = 1'b0;   // These changes should be blocked by ID_Stall
        ID_RegDst = 1'b1;
        @(posedge clock);  // Pipeline registers capture held ID values (Link=1, RegDst=0)
        #1;
        // Since ID_Stall holds ID outputs at previous values, EX_LinkRegDst should remain 2'b10
        if (EX_LinkRegDst !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] ID_Stall check: Expected EX_LinkRegDst = 2'b10 (ID_Stall holds ID outputs), got %b", EX_LinkRegDst);
        end

        // Release ID_Stall and verify new values propagate
        @(negedge clock);
        ID_Stall  = 1'b0;
        @(posedge clock);  // Now ID_Link=0, ID_RegDst=1 should register
        #1;
        if (EX_LinkRegDst !== 2'b01) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Post-ID_Stall check: Expected EX_LinkRegDst = 2'b01, got %b", EX_LinkRegDst);
        end

        // Test with flush: flush should clear registered values to defaults
        @(negedge clock);
        ID_Flush  = 1'b1;
        ID_Link   = 1'b1;
        ID_RegDst = 1'b0;
        @(posedge clock);  // Flush clears pipeline registers
        #1;
        // After flush, EX_Link and EX_RegDst should be 0, so EX_LinkRegDst = 2'b00
        if (EX_LinkRegDst !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Flush check: Expected EX_LinkRegDst = 2'b00 (flush clears), got %b", EX_LinkRegDst);
        end

        // Release flush and verify normal operation resumes
        @(negedge clock);
        ID_Flush  = 1'b0;
        ID_Link   = 1'b1;
        ID_RegDst = 1'b1;
        @(posedge clock);
        #1;
        if (EX_LinkRegDst !== 2'b10) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Post-flush check: Expected EX_LinkRegDst = 2'b10, got %b", EX_LinkRegDst);
        end

        // All checks passed
        $display("PASS: [REQ_LINK_REG_DST]");
        $finish;
    end

endmodule
