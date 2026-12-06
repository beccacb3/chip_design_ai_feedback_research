`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
// Testbench for IDEX_Stage - REQ_RESET verification
// Focus: Verify reset behavior clears all pipeline registers and outputs
// regardless of stall or flush conditions.

module tb_REQ_RESET;
    reg __req_done = 1'b0;

    // Clock and reset
    reg clock;
    reg reset;
    
    // Control signals
    reg ID_Flush;
    reg ID_Stall;
    reg EX_Stall;
    
    // ID stage inputs
    reg ID_Link;
    reg ID_RegDst;
    reg ID_ALUSrcImm;
    reg [4:0] ID_ALUOp;
    reg ID_Movn;
    reg ID_Movz;
    reg ID_LLSC;
    reg ID_MemRead;
    reg ID_MemWrite;
    reg ID_MemByte;
    reg ID_MemHalf;
    reg ID_MemSignExtend;
    reg ID_Left;
    reg ID_Right;
    reg ID_RegWrite;
    reg ID_MemtoReg;
    reg ID_ReverseEndian;
    reg [4:0] ID_Rs;
    reg [4:0] ID_Rt;
    reg ID_WantRsByEX;
    reg ID_NeedRsByEX;
    reg ID_WantRtByEX;
    reg ID_NeedRtByEX;
    reg ID_KernelMode;
    reg [31:0] ID_RestartPC;
    reg ID_IsBDS;
    reg ID_Trap;
    reg ID_TrapCond;
    reg ID_EX_CanErr;
    reg ID_M_CanErr;
    reg [31:0] ID_ReadData1;
    reg [31:0] ID_ReadData2;
    reg [16:0] ID_SignExtImm;
    
    // EX stage outputs
    wire EX_Link;
    wire [1:0] EX_LinkRegDst;
    wire EX_ALUSrcImm;
    wire [4:0] EX_ALUOp;
    wire EX_Movn;
    wire EX_Movz;
    wire EX_LLSC;
    wire EX_MemRead;
    wire EX_MemWrite;
    wire EX_MemByte;
    wire EX_MemHalf;
    wire EX_MemSignExtend;
    wire EX_Left;
    wire EX_Right;
    wire EX_RegWrite;
    wire EX_MemtoReg;
    wire EX_ReverseEndian;
    wire [4:0] EX_Rs;
    wire [4:0] EX_Rt;
    wire EX_WantRsByEX;
    wire EX_NeedRsByEX;
    wire EX_WantRtByEX;
    wire EX_NeedRtByEX;
    wire EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire EX_IsBDS;
    wire EX_Trap;
    wire EX_TrapCond;
    wire EX_EX_CanErr;
    wire EX_M_CanErr;
    wire [31:0] EX_ReadData1;
    wire [31:0] EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0] EX_Rd;
    wire [4:0] EX_Shamt;
    
    // DUT instantiation
    IDEX_Stage dut (
        .clock(clock),
        .reset(reset),
        .ID_Flush(ID_Flush),
        .ID_Stall(ID_Stall),
        .EX_Stall(EX_Stall),
        .ID_Link(ID_Link),
        .ID_RegDst(ID_RegDst),
        .ID_ALUSrcImm(ID_ALUSrcImm),
        .ID_ALUOp(ID_ALUOp),
        .ID_Movn(ID_Movn),
        .ID_Movz(ID_Movz),
        .ID_LLSC(ID_LLSC),
        .ID_MemRead(ID_MemRead),
        .ID_MemWrite(ID_MemWrite),
        .ID_MemByte(ID_MemByte),
        .ID_MemHalf(ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left(ID_Left),
        .ID_Right(ID_Right),
        .ID_RegWrite(ID_RegWrite),
        .ID_MemtoReg(ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs(ID_Rs),
        .ID_Rt(ID_Rt),
        .ID_WantRsByEX(ID_WantRsByEX),
        .ID_NeedRsByEX(ID_NeedRsByEX),
        .ID_WantRtByEX(ID_WantRtByEX),
        .ID_NeedRtByEX(ID_NeedRtByEX),
        .ID_KernelMode(ID_KernelMode),
        .ID_RestartPC(ID_RestartPC),
        .ID_IsBDS(ID_IsBDS),
        .ID_Trap(ID_Trap),
        .ID_TrapCond(ID_TrapCond),
        .ID_EX_CanErr(ID_EX_CanErr),
        .ID_M_CanErr(ID_M_CanErr),
        .ID_ReadData1(ID_ReadData1),
        .ID_ReadData2(ID_ReadData2),
        .ID_SignExtImm(ID_SignExtImm),
        .EX_Link(EX_Link),
        .EX_LinkRegDst(EX_LinkRegDst),
        .EX_ALUSrcImm(EX_ALUSrcImm),
        .EX_ALUOp(EX_ALUOp),
        .EX_Movn(EX_Movn),
        .EX_Movz(EX_Movz),
        .EX_LLSC(EX_LLSC),
        .EX_MemRead(EX_MemRead),
        .EX_MemWrite(EX_MemWrite),
        .EX_MemByte(EX_MemByte),
        .EX_MemHalf(EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left(EX_Left),
        .EX_Right(EX_Right),
        .EX_RegWrite(EX_RegWrite),
        .EX_MemtoReg(EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs(EX_Rs),
        .EX_Rt(EX_Rt),
        .EX_WantRsByEX(EX_WantRsByEX),
        .EX_NeedRsByEX(EX_NeedRsByEX),
        .EX_WantRtByEX(EX_WantRtByEX),
        .EX_NeedRtByEX(EX_NeedRtByEX),
        .EX_KernelMode(EX_KernelMode),
        .EX_RestartPC(EX_RestartPC),
        .EX_IsBDS(EX_IsBDS),
        .EX_Trap(EX_Trap),
        .EX_TrapCond(EX_TrapCond),
        .EX_EX_CanErr(EX_EX_CanErr),
        .EX_M_CanErr(EX_M_CanErr),
        .EX_ReadData1(EX_ReadData1),
        .EX_ReadData2(EX_ReadData2),
        .EX_SignExtImm(EX_SignExtImm),
        .EX_Rd(EX_Rd),
        .EX_Shamt(EX_Shamt)
    );
    
    // Clock generation
    always #5 clock = ~clock;
    
    // Task to set all ID inputs to non-zero values
    task set_all_inputs_nonzero();
        ID_Link = 1'b1;
        ID_RegDst = 1'b1;
        ID_ALUSrcImm = 1'b1;
        ID_ALUOp = 5'h1F;
        ID_Movn = 1'b1;
        ID_Movz = 1'b1;
        ID_LLSC = 1'b1;
        ID_MemRead = 1'b1;
        ID_MemWrite = 1'b1;
        ID_MemByte = 1'b1;
        ID_MemHalf = 1'b1;
        ID_MemSignExtend = 1'b1;
        ID_Left = 1'b1;
        ID_Right = 1'b1;
        ID_RegWrite = 1'b1;
        ID_MemtoReg = 1'b1;
        ID_ReverseEndian = 1'b1;
        ID_Rs = 5'h1F;
        ID_Rt = 5'h1F;
        ID_WantRsByEX = 1'b1;
        ID_NeedRsByEX = 1'b1;
        ID_WantRtByEX = 1'b1;
        ID_NeedRtByEX = 1'b1;
        ID_KernelMode = 1'b1;
        ID_RestartPC = 32'hFFFFFFFF;
        ID_IsBDS = 1'b1;
        ID_Trap = 1'b1;
        ID_TrapCond = 1'b1;
        ID_EX_CanErr = 1'b1;
        ID_M_CanErr = 1'b1;
        ID_ReadData1 = 32'hFFFFFFFF;
        ID_ReadData2 = 32'hFFFFFFFF;
        ID_SignExtImm = 17'h1FFFF;
    endtask
    
    // Task to check all outputs are zero
    task check_all_outputs_zero();
        if (EX_Link !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Link is not zero after reset"); end
        if (EX_LinkRegDst !== 2'b00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_LinkRegDst is not zero after reset"); end
        if (EX_ALUSrcImm !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ALUSrcImm is not zero after reset"); end
        if (EX_ALUOp !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ALUOp is not zero after reset"); end
        if (EX_Movn !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Movn is not zero after reset"); end
        if (EX_Movz !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Movz is not zero after reset"); end
        if (EX_LLSC !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_LLSC is not zero after reset"); end
        if (EX_MemRead !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemRead is not zero after reset"); end
        if (EX_MemWrite !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemWrite is not zero after reset"); end
        if (EX_MemByte !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemByte is not zero after reset"); end
        if (EX_MemHalf !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemHalf is not zero after reset"); end
        if (EX_MemSignExtend !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemSignExtend is not zero after reset"); end
        if (EX_Left !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Left is not zero after reset"); end
        if (EX_Right !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Right is not zero after reset"); end
        if (EX_RegWrite !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_RegWrite is not zero after reset"); end
        if (EX_MemtoReg !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_MemtoReg is not zero after reset"); end
        if (EX_ReverseEndian !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReverseEndian is not zero after reset"); end
        if (EX_Rs !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rs is not zero after reset"); end
        if (EX_Rt !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rt is not zero after reset"); end
        if (EX_WantRsByEX !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_WantRsByEX is not zero after reset"); end
        if (EX_NeedRsByEX !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRsByEX is not zero after reset"); end
        if (EX_WantRtByEX !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_WantRtByEX is not zero after reset"); end
        if (EX_NeedRtByEX !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_NeedRtByEX is not zero after reset"); end
        if (EX_KernelMode !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_KernelMode is not zero after reset"); end
        if (EX_RestartPC !== 32'h00000000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_RestartPC is not zero after reset"); end
        if (EX_IsBDS !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_IsBDS is not zero after reset"); end
        if (EX_Trap !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Trap is not zero after reset"); end
        if (EX_TrapCond !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_TrapCond is not zero after reset"); end
        if (EX_EX_CanErr !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_EX_CanErr is not zero after reset"); end
        if (EX_M_CanErr !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_M_CanErr is not zero after reset"); end
        if (EX_ReadData1 !== 32'h00000000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData1 is not zero after reset"); end
        if (EX_ReadData2 !== 32'h00000000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_ReadData2 is not zero after reset"); end
        if (EX_SignExtImm !== 32'h00000000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_SignExtImm is not zero after reset"); end
        if (EX_Rd !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Rd is not zero after reset"); end
        if (EX_Shamt !== 5'h00)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] EX_Shamt is not zero after reset"); end
    endtask
    
    // Task to apply reset and check outputs
    task apply_reset_and_check();
        // Assert reset
        reset = 1'b1;
        @(posedge clock);
        #1; // Small delay to allow outputs to settle
        check_all_outputs_zero();
        
        // Hold reset for another cycle to ensure it's stable
        @(posedge clock);
        #1;
        check_all_outputs_zero();
        
        // De-assert reset
        reset = 1'b0;
    endtask
    
    // Task to initialize all control signals to zero
    task init_control_signals();
        ID_Flush = 1'b0;
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
    endtask
    
    // Test scenario: reset_active
    task test_reset_active();
        $display("Running test_reset_active...");
        
        // Set all inputs to non-zero values
        set_all_inputs_nonzero();
        init_control_signals();
        
        // Apply reset and verify outputs are zero
        apply_reset_and_check();
        
        $display("test_reset_active PASSED");
    endtask
    
    // Test scenario: reset_with_stall
    task test_reset_with_stall();
        $display("Running test_reset_with_stall...");
        
        // Set all inputs to non-zero values
        set_all_inputs_nonzero();
        
        // Assert stall signals
        ID_Stall = 1'b1;
        EX_Stall = 1'b1;
        ID_Flush = 1'b0;
        
        // Apply reset and verify outputs are zero despite stalls
        apply_reset_and_check();
        
        $display("test_reset_with_stall PASSED");
    endtask
    
    // Test scenario: reset_with_flush
    task test_reset_with_flush();
        $display("Running test_reset_with_flush...");
        
        // Set all inputs to non-zero values
        set_all_inputs_nonzero();
        
        // Assert flush signal
        ID_Flush = 1'b1;
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        
        // Apply reset and verify outputs are zero despite flush
        apply_reset_and_check();
        
        $display("test_reset_with_flush PASSED");
    endtask
    
    // Test scenario: reset_with_stall_and_flush
    task test_reset_with_stall_and_flush();
        $display("Running test_reset_with_stall_and_flush...");
        
        // Set all inputs to non-zero values
        set_all_inputs_nonzero();
        
        // Assert both stall and flush signals
        ID_Flush = 1'b1;
        ID_Stall = 1'b1;
        EX_Stall = 1'b1;
        
        // Apply reset and verify outputs are zero
        apply_reset_and_check();
        
        $display("test_reset_with_stall_and_flush PASSED");
    endtask
    
    // Test scenario: verify reset overrides previous state
    task test_reset_overrides_state();
        $display("Running test_reset_overrides_state...");
        
        // First, set non-zero values and clock them through without reset
        reset = 1'b0;
        set_all_inputs_nonzero();
        init_control_signals();
        
        // Clock the values through
        @(posedge clock);
        #1;
        
        // Verify outputs are non-zero (to confirm state was loaded)
        if (EX_Link !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Pre-reset state not loaded correctly"); end
        
        // Now apply reset while keeping inputs non-zero
        reset = 1'b1;
        @(posedge clock);
        #1;
        
        // Verify all outputs are zero despite inputs being non-zero
        check_all_outputs_zero();
        
        // De-assert reset
        reset = 1'b0;
        
        $display("test_reset_overrides_state PASSED");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize clock and reset
        clock = 1'b0;
        reset = 1'b0;
        
        // Initialize all inputs to zero
        ID_Flush = 1'b0;
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        ID_Link = 1'b0;
        ID_RegDst = 1'b0;
        ID_ALUSrcImm = 1'b0;
        ID_ALUOp = 5'h00;
        ID_Movn = 1'b0;
        ID_Movz = 1'b0;
        ID_LLSC = 1'b0;
        ID_MemRead = 1'b0;
        ID_MemWrite = 1'b0;
        ID_MemByte = 1'b0;
        ID_MemHalf = 1'b0;
        ID_MemSignExtend = 1'b0;
        ID_Left = 1'b0;
        ID_Right = 1'b0;
        ID_RegWrite = 1'b0;
        ID_MemtoReg = 1'b0;
        ID_ReverseEndian = 1'b0;
        ID_Rs = 5'h00;
        ID_Rt = 5'h00;
        ID_WantRsByEX = 1'b0;
        ID_NeedRsByEX = 1'b0;
        ID_WantRtByEX = 1'b0;
        ID_NeedRtByEX = 1'b0;
        ID_KernelMode = 1'b0;
        ID_RestartPC = 32'h00000000;
        ID_IsBDS = 1'b0;
        ID_Trap = 1'b0;
        ID_TrapCond = 1'b0;
        ID_EX_CanErr = 1'b0;
        ID_M_CanErr = 1'b0;
        ID_ReadData1 = 32'h00000000;
        ID_ReadData2 = 32'h00000000;
        ID_SignExtImm = 17'h00000;
        
        // Wait a few clock cycles for initialization
        repeat(3) @(posedge clock);
        
        // Run all test scenarios
        test_reset_active();
        test_reset_with_stall();
        test_reset_with_flush();
        test_reset_with_stall_and_flush();
        test_reset_overrides_state();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_EX_STALL =====
// Testbench for REQ_EX_STALL requirement
// Verifies that EX_Stall holds all pipeline registers when asserted
module tb_REQ_EX_STALL;
    reg __req_done = 1'b0;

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
        .clock           (clock),
        .reset           (reset),
        .ID_Flush        (ID_Flush),
        .ID_Stall        (ID_Stall),
        .EX_Stall        (EX_Stall),
        .ID_Link         (ID_Link),
        .ID_RegDst       (ID_RegDst),
        .ID_ALUSrcImm    (ID_ALUSrcImm),
        .ID_ALUOp        (ID_ALUOp),
        .ID_Movn         (ID_Movn),
        .ID_Movz         (ID_Movz),
        .ID_LLSC         (ID_LLSC),
        .ID_MemRead      (ID_MemRead),
        .ID_MemWrite     (ID_MemWrite),
        .ID_MemByte      (ID_MemByte),
        .ID_MemHalf      (ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left         (ID_Left),
        .ID_Right        (ID_Right),
        .ID_RegWrite     (ID_RegWrite),
        .ID_MemtoReg     (ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs           (ID_Rs),
        .ID_Rt           (ID_Rt),
        .ID_WantRsByEX   (ID_WantRsByEX),
        .ID_NeedRsByEX   (ID_NeedRsByEX),
        .ID_WantRtByEX   (ID_WantRtByEX),
        .ID_NeedRtByEX   (ID_NeedRtByEX),
        .ID_KernelMode   (ID_KernelMode),
        .ID_RestartPC    (ID_RestartPC),
        .ID_IsBDS        (ID_IsBDS),
        .ID_Trap         (ID_Trap),
        .ID_TrapCond     (ID_TrapCond),
        .ID_EX_CanErr    (ID_EX_CanErr),
        .ID_M_CanErr     (ID_M_CanErr),
        .ID_ReadData1    (ID_ReadData1),
        .ID_ReadData2    (ID_ReadData2),
        .ID_SignExtImm   (ID_SignExtImm),
        .EX_Link         (EX_Link),
        .EX_LinkRegDst   (EX_LinkRegDst),
        .EX_ALUSrcImm    (EX_ALUSrcImm),
        .EX_ALUOp        (EX_ALUOp),
        .EX_Movn         (EX_Movn),
        .EX_Movz         (EX_Movz),
        .EX_LLSC         (EX_LLSC),
        .EX_MemRead      (EX_MemRead),
        .EX_MemWrite     (EX_MemWrite),
        .EX_MemByte      (EX_MemByte),
        .EX_MemHalf      (EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left         (EX_Left),
        .EX_Right        (EX_Right),
        .EX_RegWrite     (EX_RegWrite),
        .EX_MemtoReg     (EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs           (EX_Rs),
        .EX_Rt           (EX_Rt),
        .EX_WantRsByEX   (EX_WantRsByEX),
        .EX_NeedRsByEX   (EX_NeedRsByEX),
        .EX_WantRtByEX   (EX_WantRtByEX),
        .EX_NeedRtByEX   (EX_NeedRtByEX),
        .EX_KernelMode   (EX_KernelMode),
        .EX_RestartPC    (EX_RestartPC),
        .EX_IsBDS        (EX_IsBDS),
        .EX_Trap         (EX_Trap),
        .EX_TrapCond     (EX_TrapCond),
        .EX_EX_CanErr    (EX_EX_CanErr),
        .EX_M_CanErr     (EX_M_CanErr),
        .EX_ReadData1    (EX_ReadData1),
        .EX_ReadData2    (EX_ReadData2),
        .EX_SignExtImm   (EX_SignExtImm),
        .EX_Rd           (EX_Rd),
        .EX_Shamt        (EX_Shamt)
    );

    // Clock generation
    always #5 clock = ~clock;

    // Task to initialize all ID inputs to known values
    task automatic init_id_inputs();
        ID_Flush         = 1'b0;
        ID_Stall         = 1'b0;
        EX_Stall         = 1'b0;
        ID_Link          = 1'b0;
        ID_RegDst        = 1'b0;
        ID_ALUSrcImm     = 1'b0;
        ID_ALUOp         = 5'h00;
        ID_Movn          = 1'b0;
        ID_Movz          = 1'b0;
        ID_LLSC          = 1'b0;
        ID_MemRead       = 1'b0;
        ID_MemWrite      = 1'b0;
        ID_MemByte       = 1'b0;
        ID_MemHalf       = 1'b0;
        ID_MemSignExtend = 1'b0;
        ID_Left          = 1'b0;
        ID_Right         = 1'b0;
        ID_RegWrite      = 1'b0;
        ID_MemtoReg      = 1'b0;
        ID_ReverseEndian = 1'b0;
        ID_Rs            = 5'h00;
        ID_Rt            = 5'h00;
        ID_WantRsByEX    = 1'b0;
        ID_NeedRsByEX    = 1'b0;
        ID_WantRtByEX    = 1'b0;
        ID_NeedRtByEX    = 1'b0;
        ID_KernelMode    = 1'b0;
        ID_RestartPC     = 32'h00000000;
        ID_IsBDS         = 1'b0;
        ID_Trap          = 1'b0;
        ID_TrapCond      = 1'b0;
        ID_EX_CanErr     = 1'b0;
        ID_M_CanErr      = 1'b0;
        ID_ReadData1     = 32'h00000000;
        ID_ReadData2     = 32'h00000000;
        ID_SignExtImm    = 17'h00000;
    endtask

    // Task to apply a specific set of ID input values (pattern A)
    task automatic set_pattern_a();
        ID_Link          = 1'b1;
        ID_RegDst        = 1'b1;
        ID_ALUSrcImm     = 1'b1;
        ID_ALUOp         = 5'h0A;
        ID_Movn          = 1'b1;
        ID_Movz          = 1'b0;
        ID_LLSC          = 1'b1;
        ID_MemRead       = 1'b1;
        ID_MemWrite      = 1'b0;
        ID_MemByte       = 1'b1;
        ID_MemHalf       = 1'b0;
        ID_MemSignExtend = 1'b1;
        ID_Left          = 1'b1;
        ID_Right         = 1'b0;
        ID_RegWrite      = 1'b1;
        ID_MemtoReg      = 1'b1;
        ID_ReverseEndian = 1'b0;
        ID_Rs            = 5'h03;
        ID_Rt            = 5'h07;
        ID_WantRsByEX    = 1'b1;
        ID_NeedRsByEX    = 1'b0;
        ID_WantRtByEX    = 1'b1;
        ID_NeedRtByEX    = 1'b0;
        ID_KernelMode    = 1'b1;
        ID_RestartPC     = 32'hDEADBEEF;
        ID_IsBDS         = 1'b1;
        ID_Trap          = 1'b0;
        ID_TrapCond      = 1'b1;
        ID_EX_CanErr     = 1'b1;
        ID_M_CanErr      = 1'b0;
        ID_ReadData1     = 32'hAAAA5555;
        ID_ReadData2     = 32'h5555AAAA;
        ID_SignExtImm    = 17'h0AAAA;
    endtask

    // Task to apply a different set of ID input values (pattern B)
    task automatic set_pattern_b();
        ID_Link          = 1'b0;
        ID_RegDst        = 1'b0;
        ID_ALUSrcImm     = 1'b0;
        ID_ALUOp         = 5'h15;
        ID_Movn          = 1'b0;
        ID_Movz          = 1'b1;
        ID_LLSC          = 1'b0;
        ID_MemRead       = 1'b0;
        ID_MemWrite      = 1'b1;
        ID_MemByte       = 1'b0;
        ID_MemHalf       = 1'b1;
        ID_MemSignExtend = 1'b0;
        ID_Left          = 1'b0;
        ID_Right         = 1'b1;
        ID_RegWrite      = 1'b0;
        ID_MemtoReg      = 1'b0;
        ID_ReverseEndian = 1'b1;
        ID_Rs            = 5'h1F;
        ID_Rt            = 5'h10;
        ID_WantRsByEX    = 1'b0;
        ID_NeedRsByEX    = 1'b1;
        ID_WantRtByEX    = 1'b0;
        ID_NeedRtByEX    = 1'b1;
        ID_KernelMode    = 1'b0;
        ID_RestartPC     = 32'h12345678;
        ID_IsBDS         = 1'b0;
        ID_Trap          = 1'b1;
        ID_TrapCond      = 1'b0;
        ID_EX_CanErr     = 1'b0;
        ID_M_CanErr      = 1'b1;
        ID_ReadData1     = 32'hF0F0F0F0;
        ID_ReadData2     = 32'h0F0F0F0F;
        ID_SignExtImm    = 17'h15555;
    endtask

    // Task to capture all EX outputs into a reference structure
    task automatic capture_ex_outputs(
        output logic        cap_Link,
        output logic [1:0]  cap_LinkRegDst,
        output logic        cap_ALUSrcImm,
        output logic [4:0]  cap_ALUOp,
        output logic        cap_Movn,
        output logic        cap_Movz,
        output logic        cap_LLSC,
        output logic        cap_MemRead,
        output logic        cap_MemWrite,
        output logic        cap_MemByte,
        output logic        cap_MemHalf,
        output logic        cap_MemSignExtend,
        output logic        cap_Left,
        output logic        cap_Right,
        output logic        cap_RegWrite,
        output logic        cap_MemtoReg,
        output logic        cap_ReverseEndian,
        output logic [4:0]  cap_Rs,
        output logic [4:0]  cap_Rt,
        output logic        cap_WantRsByEX,
        output logic        cap_NeedRsByEX,
        output logic        cap_WantRtByEX,
        output logic        cap_NeedRtByEX,
        output logic        cap_KernelMode,
        output logic [31:0] cap_RestartPC,
        output logic        cap_IsBDS,
        output logic        cap_Trap,
        output logic        cap_TrapCond,
        output logic        cap_EX_CanErr,
        output logic        cap_M_CanErr,
        output logic [31:0] cap_ReadData1,
        output logic [31:0] cap_ReadData2,
        output logic [31:0] cap_SignExtImm,
        output logic [4:0]  cap_Rd,
        output logic [4:0]  cap_Shamt
    );
        cap_Link          = EX_Link;
        cap_LinkRegDst    = EX_LinkRegDst;
        cap_ALUSrcImm     = EX_ALUSrcImm;
        cap_ALUOp         = EX_ALUOp;
        cap_Movn          = EX_Movn;
        cap_Movz          = EX_Movz;
        cap_LLSC          = EX_LLSC;
        cap_MemRead       = EX_MemRead;
        cap_MemWrite      = EX_MemWrite;
        cap_MemByte       = EX_MemByte;
        cap_MemHalf       = EX_MemHalf;
        cap_MemSignExtend = EX_MemSignExtend;
        cap_Left          = EX_Left;
        cap_Right         = EX_Right;
        cap_RegWrite      = EX_RegWrite;
        cap_MemtoReg      = EX_MemtoReg;
        cap_ReverseEndian = EX_ReverseEndian;
        cap_Rs            = EX_Rs;
        cap_Rt            = EX_Rt;
        cap_WantRsByEX    = EX_WantRsByEX;
        cap_NeedRsByEX    = EX_NeedRsByEX;
        cap_WantRtByEX    = EX_WantRtByEX;
        cap_NeedRtByEX    = EX_NeedRtByEX;
        cap_KernelMode    = EX_KernelMode;
        cap_RestartPC     = EX_RestartPC;
        cap_IsBDS         = EX_IsBDS;
        cap_Trap          = EX_Trap;
        cap_TrapCond      = EX_TrapCond;
        cap_EX_CanErr     = EX_EX_CanErr;
        cap_M_CanErr      = EX_M_CanErr;
        cap_ReadData1     = EX_ReadData1;
        cap_ReadData2     = EX_ReadData2;
        cap_SignExtImm    = EX_SignExtImm;
        cap_Rd            = EX_Rd;
        cap_Shamt         = EX_Shamt;
    endtask

    // Task to compare captured outputs against current EX outputs
    task automatic check_ex_outputs_unchanged(
        input logic        ref_Link,
        input logic [1:0]  ref_LinkRegDst,
        input logic        ref_ALUSrcImm,
        input logic [4:0]  ref_ALUOp,
        input logic        ref_Movn,
        input logic        ref_Movz,
        input logic        ref_LLSC,
        input logic        ref_MemRead,
        input logic        ref_MemWrite,
        input logic        ref_MemByte,
        input logic        ref_MemHalf,
        input logic        ref_MemSignExtend,
        input logic        ref_Left,
        input logic        ref_Right,
        input logic        ref_RegWrite,
        input logic        ref_MemtoReg,
        input logic        ref_ReverseEndian,
        input logic [4:0]  ref_Rs,
        input logic [4:0]  ref_Rt,
        input logic        ref_WantRsByEX,
        input logic        ref_NeedRsByEX,
        input logic        ref_WantRtByEX,
        input logic        ref_NeedRtByEX,
        input logic        ref_KernelMode,
        input logic [31:0] ref_RestartPC,
        input logic        ref_IsBDS,
        input logic        ref_Trap,
        input logic        ref_TrapCond,
        input logic        ref_EX_CanErr,
        input logic        ref_M_CanErr,
        input logic [31:0] ref_ReadData1,
        input logic [31:0] ref_ReadData2,
        input logic [31:0] ref_SignExtImm,
        input logic [4:0]  ref_Rd,
        input logic [4:0]  ref_Shamt,
        input string        check_label
    );
        if (EX_Link !== ref_Link)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Link changed from %b to %b", check_label, ref_Link, EX_Link); end
        if (EX_LinkRegDst !== ref_LinkRegDst)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_LinkRegDst changed from %b to %b", check_label, ref_LinkRegDst, EX_LinkRegDst); end
        if (EX_ALUSrcImm !== ref_ALUSrcImm)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ALUSrcImm changed from %b to %b", check_label, ref_ALUSrcImm, EX_ALUSrcImm); end
        if (EX_ALUOp !== ref_ALUOp)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ALUOp changed from %h to %h", check_label, ref_ALUOp, EX_ALUOp); end
        if (EX_Movn !== ref_Movn)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Movn changed from %b to %b", check_label, ref_Movn, EX_Movn); end
        if (EX_Movz !== ref_Movz)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Movz changed from %b to %b", check_label, ref_Movz, EX_Movz); end
        if (EX_LLSC !== ref_LLSC)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_LLSC changed from %b to %b", check_label, ref_LLSC, EX_LLSC); end
        if (EX_MemRead !== ref_MemRead)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemRead changed from %b to %b", check_label, ref_MemRead, EX_MemRead); end
        if (EX_MemWrite !== ref_MemWrite)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemWrite changed from %b to %b", check_label, ref_MemWrite, EX_MemWrite); end
        if (EX_MemByte !== ref_MemByte)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemByte changed from %b to %b", check_label, ref_MemByte, EX_MemByte); end
        if (EX_MemHalf !== ref_MemHalf)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemHalf changed from %b to %b", check_label, ref_MemHalf, EX_MemHalf); end
        if (EX_MemSignExtend !== ref_MemSignExtend)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemSignExtend changed from %b to %b", check_label, ref_MemSignExtend, EX_MemSignExtend); end
        if (EX_Left !== ref_Left)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Left changed from %b to %b", check_label, ref_Left, EX_Left); end
        if (EX_Right !== ref_Right)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Right changed from %b to %b", check_label, ref_Right, EX_Right); end
        if (EX_RegWrite !== ref_RegWrite)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_RegWrite changed from %b to %b", check_label, ref_RegWrite, EX_RegWrite); end
        if (EX_MemtoReg !== ref_MemtoReg)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_MemtoReg changed from %b to %b", check_label, ref_MemtoReg, EX_MemtoReg); end
        if (EX_ReverseEndian !== ref_ReverseEndian)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReverseEndian changed from %b to %b", check_label, ref_ReverseEndian, EX_ReverseEndian); end
        if (EX_Rs !== ref_Rs)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rs changed from %h to %h", check_label, ref_Rs, EX_Rs); end
        if (EX_Rt !== ref_Rt)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rt changed from %h to %h", check_label, ref_Rt, EX_Rt); end
        if (EX_WantRsByEX !== ref_WantRsByEX)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_WantRsByEX changed from %b to %b", check_label, ref_WantRsByEX, EX_WantRsByEX); end
        if (EX_NeedRsByEX !== ref_NeedRsByEX)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_NeedRsByEX changed from %b to %b", check_label, ref_NeedRsByEX, EX_NeedRsByEX); end
        if (EX_WantRtByEX !== ref_WantRtByEX)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_WantRtByEX changed from %b to %b", check_label, ref_WantRtByEX, EX_WantRtByEX); end
        if (EX_NeedRtByEX !== ref_NeedRtByEX)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_NeedRtByEX changed from %b to %b", check_label, ref_NeedRtByEX, EX_NeedRtByEX); end
        if (EX_KernelMode !== ref_KernelMode)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_KernelMode changed from %b to %b", check_label, ref_KernelMode, EX_KernelMode); end
        if (EX_RestartPC !== ref_RestartPC)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_RestartPC changed from %h to %h", check_label, ref_RestartPC, EX_RestartPC); end
        if (EX_IsBDS !== ref_IsBDS)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_IsBDS changed from %b to %b", check_label, ref_IsBDS, EX_IsBDS); end
        if (EX_Trap !== ref_Trap)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Trap changed from %b to %b", check_label, ref_Trap, EX_Trap); end
        if (EX_TrapCond !== ref_TrapCond)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_TrapCond changed from %b to %b", check_label, ref_TrapCond, EX_TrapCond); end
        if (EX_EX_CanErr !== ref_EX_CanErr)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_EX_CanErr changed from %b to %b", check_label, ref_EX_CanErr, EX_EX_CanErr); end
        if (EX_M_CanErr !== ref_M_CanErr)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_M_CanErr changed from %b to %b", check_label, ref_M_CanErr, EX_M_CanErr); end
        if (EX_ReadData1 !== ref_ReadData1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReadData1 changed from %h to %h", check_label, ref_ReadData1, EX_ReadData1); end
        if (EX_ReadData2 !== ref_ReadData2)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_ReadData2 changed from %h to %h", check_label, ref_ReadData2, EX_ReadData2); end
        if (EX_SignExtImm !== ref_SignExtImm)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_SignExtImm changed from %h to %h", check_label, ref_SignExtImm, EX_SignExtImm); end
        if (EX_Rd !== ref_Rd)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Rd changed from %h to %h", check_label, ref_Rd, EX_Rd); end
        if (EX_Shamt !== ref_Shamt)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] %s: EX_Shamt changed from %h to %h", check_label, ref_Shamt, EX_Shamt); end
    endtask

    // Task to apply reset and verify outputs are cleared
    task automatic apply_reset();
        reset = 1'b1;
        @(posedge clock);
        #1; // Small delay to allow outputs to settle
        reset = 1'b0;
    endtask

    // Variables to hold captured reference outputs
    logic        ref_Link;
    logic [1:0]  ref_LinkRegDst;
    logic        ref_ALUSrcImm;
    logic [4:0]  ref_ALUOp;
    logic        ref_Movn;
    logic        ref_Movz;
    logic        ref_LLSC;
    logic        ref_MemRead;
    logic        ref_MemWrite;
    logic        ref_MemByte;
    logic        ref_MemHalf;
    logic        ref_MemSignExtend;
    logic        ref_Left;
    logic        ref_Right;
    logic        ref_RegWrite;
    logic        ref_MemtoReg;
    logic        ref_ReverseEndian;
    logic [4:0]  ref_Rs;
    logic [4:0]  ref_Rt;
    logic        ref_WantRsByEX;
    logic        ref_NeedRsByEX;
    logic        ref_WantRtByEX;
    logic        ref_NeedRtByEX;
    logic        ref_KernelMode;
    logic [31:0] ref_RestartPC;
    logic        ref_IsBDS;
    logic        ref_Trap;
    logic        ref_TrapCond;
    logic        ref_EX_CanErr;
    logic        ref_M_CanErr;
    logic [31:0] ref_ReadData1;
    logic [31:0] ref_ReadData2;
    logic [31:0] ref_SignExtImm;
    logic [4:0]  ref_Rd;
    logic [4:0]  ref_Shamt;

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize
        clock = 1'b0;
        init_id_inputs();
        reset = 1'b1;

        // Apply reset
        repeat(2) @(posedge clock);
        #1;
        reset = 1'b0;
        @(posedge clock);
        #1;

        // --------------------------------------------------------
        // Scenario 1: ex_stall_active
        // Description: Assert EX_Stall alone and verify all pipeline
        // registers hold their current values.
        // --------------------------------------------------------
        $display("Running scenario: ex_stall_active");

        // First, load pattern A into the pipeline (no stall)
        set_pattern_a();
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        ID_Flush = 1'b0;
        @(posedge clock);
        #1;

        // Capture the outputs after pattern A is loaded
        capture_ex_outputs(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt
        );

        // Now change ID inputs to pattern B, but assert EX_Stall
        set_pattern_b();
        ID_Stall = 1'b0;
        EX_Stall = 1'b1;
        ID_Flush = 1'b0;
        @(posedge clock);
        #1;

        // Check that EX outputs remain unchanged (still pattern A)
        check_ex_outputs_unchanged(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt,
            "ex_stall_active"
        );

        // Release EX_Stall and verify pattern B propagates
        EX_Stall = 1'b0;
        @(posedge clock);
        #1;

        // Now outputs should reflect pattern B
        if (EX_Link !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_active: After releasing stall, EX_Link should be 0"); end
        if (EX_ReadData1 !== 32'hF0F0F0F0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_active: After releasing stall, EX_ReadData1 mismatch"); end
        if (EX_ReadData2 !== 32'h0F0F0F0F)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_active: After releasing stall, EX_ReadData2 mismatch"); end

        $display("Scenario ex_stall_active PASSED");

        // --------------------------------------------------------
        // Scenario 2: ex_stall_with_id_stall
        // Description: Assert both EX_Stall and ID_Stall simultaneously.
        // EX_Stall should still hold EX stage registers.
        // --------------------------------------------------------
        $display("Running scenario: ex_stall_with_id_stall");

        // Reset and load pattern A
        apply_reset();
        @(posedge clock);
        #1;

        set_pattern_a();
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        ID_Flush = 1'b0;
        @(posedge clock);
        #1;

        // Capture pattern A outputs
        capture_ex_outputs(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt
        );

        // Change ID inputs to pattern B, assert both EX_Stall and ID_Stall
        set_pattern_b();
        ID_Stall = 1'b1;
        EX_Stall = 1'b1;
        ID_Flush = 1'b0;
        @(posedge clock);
        #1;

        // EX outputs should remain unchanged (pattern A)
        check_ex_outputs_unchanged(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt,
            "ex_stall_with_id_stall"
        );

        // Release both stalls, pattern B should propagate
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        @(posedge clock);
        #1;

        if (EX_ReadData1 !== 32'hF0F0F0F0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_with_id_stall: After releasing stalls, EX_ReadData1 mismatch"); end
        if (EX_ReadData2 !== 32'h0F0F0F0F)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_with_id_stall: After releasing stalls, EX_ReadData2 mismatch"); end

        $display("Scenario ex_stall_with_id_stall PASSED");

        // --------------------------------------------------------
        // Scenario 3: ex_stall_with_flush
        // Description: Assert both EX_Stall and ID_Flush.
        // EX_Stall should prevent the flush from affecting EX stage registers.
        // --------------------------------------------------------
        $display("Running scenario: ex_stall_with_flush");

        // Reset and load pattern A
        apply_reset();
        @(posedge clock);
        #1;

        set_pattern_a();
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        ID_Flush = 1'b0;
        @(posedge clock);
        #1;

        // Capture pattern A outputs
        capture_ex_outputs(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt
        );

        // Assert both EX_Stall and ID_Flush, change ID inputs
        set_pattern_b();
        ID_Stall = 1'b0;
        EX_Stall = 1'b1;
        ID_Flush = 1'b1;
        @(posedge clock);
        #1;

        // EX outputs should remain unchanged (pattern A) because EX_Stall prevents flush
        check_ex_outputs_unchanged(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt,
            "ex_stall_with_flush"
        );

        // Release EX_Stall but keep ID_Flush; now flush should take effect
        EX_Stall = 1'b0;
        ID_Flush = 1'b1;
        @(posedge clock);
        #1;

        // After flush, all control outputs should be cleared
        if (EX_Link !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_with_flush: After releasing stall with flush, EX_Link should be 0"); end
        if (EX_RegWrite !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_with_flush: After releasing stall with flush, EX_RegWrite should be 0"); end
        if (EX_MemRead !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_with_flush: After releasing stall with flush, EX_MemRead should be 0"); end
        if (EX_MemWrite !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] ex_stall_with_flush: After releasing stall with flush, EX_MemWrite should be 0"); end

        $display("Scenario ex_stall_with_flush PASSED");

        // --------------------------------------------------------
        // Scenario 4: stall_with_changed_operand
        // Description: Assert EX_Stall, change operand data on ID inputs,
        // verify EX stage registers hold original values.
        // --------------------------------------------------------
        $display("Running scenario: stall_with_changed_operand");

        // Reset and load pattern A
        apply_reset();
        @(posedge clock);
        #1;

        set_pattern_a();
        ID_Stall = 1'b0;
        EX_Stall = 1'b0;
        ID_Flush = 1'b0;
        @(posedge clock);
        #1;

        // Capture pattern A outputs
        capture_ex_outputs(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt
        );

        // Assert EX_Stall and change only operand data (keep control signals same as pattern A
        // but change ReadData1, ReadData2, SignExtImm)
        ID_ReadData1  = 32'hFFFFFFFF;
        ID_ReadData2  = 32'h00000000;
        ID_SignExtImm = 17'h1FFFF;
        ID_Stall      = 1'b0;
        EX_Stall      = 1'b1;
        ID_Flush      = 1'b0;
        @(posedge clock);
        #1;

        // EX outputs should remain unchanged (original pattern A values)
        check_ex_outputs_unchanged(
            ref_Link, ref_LinkRegDst, ref_ALUSrcImm, ref_ALUOp,
            ref_Movn, ref_Movz, ref_LLSC, ref_MemRead, ref_MemWrite,
            ref_MemByte, ref_MemHalf, ref_MemSignExtend, ref_Left, ref_Right,
            ref_RegWrite, ref_MemtoReg, ref_ReverseEndian, ref_Rs, ref_Rt,
            ref_WantRsByEX, ref_NeedRsByEX, ref_WantRtByEX, ref_NeedRtByEX,
            ref_KernelMode, ref_RestartPC, ref_IsBDS, ref_Trap, ref_TrapCond,
            ref_EX_CanErr, ref_M_CanErr, ref_ReadData1, ref_ReadData2,
            ref_SignExtImm, ref_Rd, ref_Shamt,
            "stall_with_changed_operand"
        );

        // Release EX_Stall, new operands should propagate
        EX_Stall = 1'b0;
        @(posedge clock);
        #1;

        if (EX_ReadData1 !== 32'hFFFFFFFF)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] stall_with_changed_operand: After releasing stall, EX_ReadData1 should be FFFFFFFF"); end
        if (EX_ReadData2 !== 32'h00000000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] stall_with_changed_operand: After releasing stall, EX_ReadData2 should be 00000000"); end

        $display("Scenario stall_with_changed_operand PASSED");

        // --------------------------------------------------------
        // All scenarios passed
        // --------------------------------------------------------
        $display("PASS: [REQ_EX_STALL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_NORMAL_PASS_THROUGH =====
// Testbench for IDEX_Stage: REQ_NORMAL_PASS_THROUGH
// Verifies that when no reset, stall, or flush is asserted,
// all pipeline registers capture the ID inputs on the rising clock edge.

module tb_REQ_NORMAL_PASS_THROUGH;
    reg __req_done = 1'b0;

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
        .clock            (clock),
        .reset            (reset),
        .ID_Flush         (ID_Flush),
        .ID_Stall         (ID_Stall),
        .EX_Stall         (EX_Stall),
        .ID_Link          (ID_Link),
        .ID_RegDst        (ID_RegDst),
        .ID_ALUSrcImm     (ID_ALUSrcImm),
        .ID_ALUOp         (ID_ALUOp),
        .ID_Movn          (ID_Movn),
        .ID_Movz          (ID_Movz),
        .ID_LLSC          (ID_LLSC),
        .ID_MemRead       (ID_MemRead),
        .ID_MemWrite      (ID_MemWrite),
        .ID_MemByte       (ID_MemByte),
        .ID_MemHalf       (ID_MemHalf),
        .ID_MemSignExtend (ID_MemSignExtend),
        .ID_Left          (ID_Left),
        .ID_Right         (ID_Right),
        .ID_RegWrite      (ID_RegWrite),
        .ID_MemtoReg      (ID_MemtoReg),
        .ID_ReverseEndian (ID_ReverseEndian),
        .ID_Rs            (ID_Rs),
        .ID_Rt            (ID_Rt),
        .ID_WantRsByEX    (ID_WantRsByEX),
        .ID_NeedRsByEX    (ID_NeedRsByEX),
        .ID_WantRtByEX    (ID_WantRtByEX),
        .ID_NeedRtByEX    (ID_NeedRtByEX),
        .ID_KernelMode    (ID_KernelMode),
        .ID_RestartPC     (ID_RestartPC),
        .ID_IsBDS         (ID_IsBDS),
        .ID_Trap          (ID_Trap),
        .ID_TrapCond      (ID_TrapCond),
        .ID_EX_CanErr     (ID_EX_CanErr),
        .ID_M_CanErr      (ID_M_CanErr),
        .ID_ReadData1     (ID_ReadData1),
        .ID_ReadData2     (ID_ReadData2),
        .ID_SignExtImm    (ID_SignExtImm),
        .EX_Link          (EX_Link),
        .EX_LinkRegDst    (EX_LinkRegDst),
        .EX_ALUSrcImm     (EX_ALUSrcImm),
        .EX_ALUOp         (EX_ALUOp),
        .EX_Movn          (EX_Movn),
        .EX_Movz          (EX_Movz),
        .EX_LLSC          (EX_LLSC),
        .EX_MemRead       (EX_MemRead),
        .EX_MemWrite      (EX_MemWrite),
        .EX_MemByte       (EX_MemByte),
        .EX_MemHalf       (EX_MemHalf),
        .EX_MemSignExtend (EX_MemSignExtend),
        .EX_Left          (EX_Left),
        .EX_Right         (EX_Right),
        .EX_RegWrite      (EX_RegWrite),
        .EX_MemtoReg      (EX_MemtoReg),
        .EX_ReverseEndian (EX_ReverseEndian),
        .EX_Rs            (EX_Rs),
        .EX_Rt            (EX_Rt),
        .EX_WantRsByEX    (EX_WantRsByEX),
        .EX_NeedRsByEX    (EX_NeedRsByEX),
        .EX_WantRtByEX    (EX_WantRtByEX),
        .EX_NeedRtByEX    (EX_NeedRtByEX),
        .EX_KernelMode    (EX_KernelMode),
        .EX_RestartPC     (EX_RestartPC),
        .EX_IsBDS         (EX_IsBDS),
        .EX_Trap          (EX_Trap),
        .EX_TrapCond      (EX_TrapCond),
        .EX_EX_CanErr     (EX_EX_CanErr),
        .EX_M_CanErr      (EX_M_CanErr),
        .EX_ReadData1     (EX_ReadData1),
        .EX_ReadData2     (EX_ReadData2),
        .EX_SignExtImm    (EX_SignExtImm),
        .EX_Rd            (EX_Rd),
        .EX_Shamt         (EX_Shamt)
    );

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset with proper initialization
    task apply_reset;
        begin
            // Assert reset for multiple cycles to ensure all registers initialize
            reset <= 1'b1;
            ID_Flush  <= 1'b0;
            ID_Stall  <= 1'b0;
            EX_Stall  <= 1'b0;
            // Initialize all ID inputs to known values during reset
            ID_Link          <= 1'b0;
            ID_RegDst        <= 1'b0;
            ID_ALUSrcImm     <= 1'b0;
            ID_ALUOp         <= 5'b00000;
            ID_Movn          <= 1'b0;
            ID_Movz          <= 1'b0;
            ID_LLSC          <= 1'b0;
            ID_MemRead       <= 1'b0;
            ID_MemWrite      <= 1'b0;
            ID_MemByte       <= 1'b0;
            ID_MemHalf       <= 1'b0;
            ID_MemSignExtend <= 1'b0;
            ID_Left          <= 1'b0;
            ID_Right         <= 1'b0;
            ID_RegWrite      <= 1'b0;
            ID_MemtoReg      <= 1'b0;
            ID_ReverseEndian <= 1'b0;
            ID_Rs            <= 5'b00000;
            ID_Rt            <= 5'b00000;
            ID_WantRsByEX    <= 1'b0;
            ID_NeedRsByEX    <= 1'b0;
            ID_WantRtByEX    <= 1'b0;
            ID_NeedRtByEX    <= 1'b0;
            ID_KernelMode    <= 1'b0;
            ID_RestartPC     <= 32'h00000000;
            ID_IsBDS         <= 1'b0;
            ID_Trap          <= 1'b0;
            ID_TrapCond      <= 1'b0;
            ID_EX_CanErr     <= 1'b0;
            ID_M_CanErr      <= 1'b0;
            ID_ReadData1     <= 32'h00000000;
            ID_ReadData2     <= 32'h00000000;
            ID_SignExtImm    <= 17'b0_0000_0000_0000_0000;
            repeat (3) @(posedge clock);
            // Deassert reset
            reset <= 1'b0;
            // Wait additional cycles for reset to propagate and outputs to stabilize
            repeat (2) @(posedge clock);
        end
    endtask

    // Task to set all ID inputs to a known pattern
    task set_id_inputs(
        input bit         link,
        input bit         regdst,
        input bit         alusrcimm,
        input bit [4:0]   aluop,
        input bit         movn,
        input bit         movz,
        input bit         llsc,
        input bit         memread,
        input bit         memwrite,
        input bit         membyte,
        input bit         memhalf,
        input bit         memsignextend,
        input bit         left,
        input bit         right,
        input bit         regwrite,
        input bit         memtoreg,
        input bit         reverseendian,
        input bit [4:0]   rs,
        input bit [4:0]   rt,
        input bit         wantrsbyex,
        input bit         needrsbyex,
        input bit         wantrtbyex,
        input bit         needrtbyex,
        input bit         kernelmode,
        input bit [31:0]  restartpc,
        input bit         isbds,
        input bit         trap,
        input bit         trapcond,
        input bit         excanerr,
        input bit         mcanerr,
        input bit [31:0]  readdata1,
        input bit [31:0]  readdata2,
        input bit [16:0]  signextimm
    );
        begin
            ID_Link          <= link;
            ID_RegDst        <= regdst;
            ID_ALUSrcImm     <= alusrcimm;
            ID_ALUOp         <= aluop;
            ID_Movn          <= movn;
            ID_Movz          <= movz;
            ID_LLSC          <= llsc;
            ID_MemRead       <= memread;
            ID_MemWrite      <= memwrite;
            ID_MemByte       <= membyte;
            ID_MemHalf       <= memhalf;
            ID_MemSignExtend <= memsignextend;
            ID_Left          <= left;
            ID_Right         <= right;
            ID_RegWrite      <= regwrite;
            ID_MemtoReg      <= memtoreg;
            ID_ReverseEndian <= reverseendian;
            ID_Rs            <= rs;
            ID_Rt            <= rt;
            ID_WantRsByEX    <= wantrsbyex;
            ID_NeedRsByEX    <= needrsbyex;
            ID_WantRtByEX    <= wantrtbyex;
            ID_NeedRtByEX    <= needrtbyex;
            ID_KernelMode    <= kernelmode;
            ID_RestartPC     <= restartpc;
            ID_IsBDS         <= isbds;
            ID_Trap          <= trap;
            ID_TrapCond      <= trapcond;
            ID_EX_CanErr     <= excanerr;
            ID_M_CanErr      <= mcanerr;
            ID_ReadData1     <= readdata1;
            ID_ReadData2     <= readdata2;
            ID_SignExtImm    <= signextimm;
        end
    endtask

    // Task to check all EX outputs against expected values
    task check_ex_outputs(
        input string       test_name,
        input bit          exp_link,
        input bit [1:0]    exp_linkregdst,
        input bit          exp_alusrcimm,
        input bit [4:0]    exp_aluop,
        input bit          exp_movn,
        input bit          exp_movz,
        input bit          exp_llsc,
        input bit          exp_memread,
        input bit          exp_memwrite,
        input bit          exp_membyte,
        input bit          exp_memhalf,
        input bit          exp_memsignextend,
        input bit          exp_left,
        input bit          exp_right,
        input bit          exp_regwrite,
        input bit          exp_memtoreg,
        input bit          exp_reverseendian,
        input bit [4:0]    exp_rs,
        input bit [4:0]    exp_rt,
        input bit          exp_wantrsbyex,
        input bit          exp_needrsbyex,
        input bit          exp_wantrtbyex,
        input bit          exp_needrtbyex,
        input bit          exp_kernelmode,
        input bit [31:0]   exp_restartpc,
        input bit          exp_isbds,
        input bit          exp_trap,
        input bit          exp_trapcond,
        input bit          exp_excanerr,
        input bit          exp_mcanerr,
        input bit [31:0]   exp_readdata1,
        input bit [31:0]   exp_readdata2,
        input bit [31:0]   exp_signextimm,
        input bit [4:0]    exp_rd,
        input bit [4:0]    exp_shamt
    );
        begin
            if (EX_Link !== exp_link)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Link mismatch. Expected %b, got %b", test_name, exp_link, EX_Link); end
            if (EX_LinkRegDst !== exp_linkregdst)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_LinkRegDst mismatch. Expected %b, got %b", test_name, exp_linkregdst, EX_LinkRegDst); end
            if (EX_ALUSrcImm !== exp_alusrcimm)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ALUSrcImm mismatch. Expected %b, got %b", test_name, exp_alusrcimm, EX_ALUSrcImm); end
            if (EX_ALUOp !== exp_aluop)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ALUOp mismatch. Expected %b, got %b", test_name, exp_aluop, EX_ALUOp); end
            if (EX_Movn !== exp_movn)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Movn mismatch. Expected %b, got %b", test_name, exp_movn, EX_Movn); end
            if (EX_Movz !== exp_movz)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Movz mismatch. Expected %b, got %b", test_name, exp_movz, EX_Movz); end
            if (EX_LLSC !== exp_llsc)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_LLSC mismatch. Expected %b, got %b", test_name, exp_llsc, EX_LLSC); end
            if (EX_MemRead !== exp_memread)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemRead mismatch. Expected %b, got %b", test_name, exp_memread, EX_MemRead); end
            if (EX_MemWrite !== exp_memwrite)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemWrite mismatch. Expected %b, got %b", test_name, exp_memwrite, EX_MemWrite); end
            if (EX_MemByte !== exp_membyte)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemByte mismatch. Expected %b, got %b", test_name, exp_membyte, EX_MemByte); end
            if (EX_MemHalf !== exp_memhalf)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemHalf mismatch. Expected %b, got %b", test_name, exp_memhalf, EX_MemHalf); end
            if (EX_MemSignExtend !== exp_memsignextend)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemSignExtend mismatch. Expected %b, got %b", test_name, exp_memsignextend, EX_MemSignExtend); end
            if (EX_Left !== exp_left)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Left mismatch. Expected %b, got %b", test_name, exp_left, EX_Left); end
            if (EX_Right !== exp_right)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Right mismatch. Expected %b, got %b", test_name, exp_right, EX_Right); end
            if (EX_RegWrite !== exp_regwrite)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_RegWrite mismatch. Expected %b, got %b", test_name, exp_regwrite, EX_RegWrite); end
            if (EX_MemtoReg !== exp_memtoreg)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemtoReg mismatch. Expected %b, got %b", test_name, exp_memtoreg, EX_MemtoReg); end
            if (EX_ReverseEndian !== exp_reverseendian)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ReverseEndian mismatch. Expected %b, got %b", test_name, exp_reverseendian, EX_ReverseEndian); end
            if (EX_Rs !== exp_rs)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Rs mismatch. Expected %b, got %b", test_name, exp_rs, EX_Rs); end
            if (EX_Rt !== exp_rt)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Rt mismatch. Expected %b, got %b", test_name, exp_rt, EX_Rt); end
            if (EX_WantRsByEX !== exp_wantrsbyex)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_WantRsByEX mismatch. Expected %b, got %b", test_name, exp_wantrsbyex, EX_WantRsByEX); end
            if (EX_NeedRsByEX !== exp_needrsbyex)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_NeedRsByEX mismatch. Expected %b, got %b", test_name, exp_needrsbyex, EX_NeedRsByEX); end
            if (EX_WantRtByEX !== exp_wantrtbyex)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_WantRtByEX mismatch. Expected %b, got %b", test_name, exp_wantrtbyex, EX_WantRtByEX); end
            if (EX_NeedRtByEX !== exp_needrtbyex)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_NeedRtByEX mismatch. Expected %b, got %b", test_name, exp_needrtbyex, EX_NeedRtByEX); end
            if (EX_KernelMode !== exp_kernelmode)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_KernelMode mismatch. Expected %b, got %b", test_name, exp_kernelmode, EX_KernelMode); end
            if (EX_RestartPC !== exp_restartpc)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_RestartPC mismatch. Expected %h, got %h", test_name, exp_restartpc, EX_RestartPC); end
            if (EX_IsBDS !== exp_isbds)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_IsBDS mismatch. Expected %b, got %b", test_name, exp_isbds, EX_IsBDS); end
            if (EX_Trap !== exp_trap)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Trap mismatch. Expected %b, got %b", test_name, exp_trap, EX_Trap); end
            if (EX_TrapCond !== exp_trapcond)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_TrapCond mismatch. Expected %b, got %b", test_name, exp_trapcond, EX_TrapCond); end
            if (EX_EX_CanErr !== exp_excanerr)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_EX_CanErr mismatch. Expected %b, got %b", test_name, exp_excanerr, EX_EX_CanErr); end
            if (EX_M_CanErr !== exp_mcanerr)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_M_CanErr mismatch. Expected %b, got %b", test_name, exp_mcanerr, EX_M_CanErr); end
            if (EX_ReadData1 !== exp_readdata1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ReadData1 mismatch. Expected %h, got %h", test_name, exp_readdata1, EX_ReadData1); end
            if (EX_ReadData2 !== exp_readdata2)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ReadData2 mismatch. Expected %h, got %h", test_name, exp_readdata2, EX_ReadData2); end
            if (EX_SignExtImm !== exp_signextimm)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_SignExtImm mismatch. Expected %h, got %h", test_name, exp_signextimm, EX_SignExtImm); end
            if (EX_Rd !== exp_rd)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Rd mismatch. Expected %b, got %b", test_name, exp_rd, EX_Rd); end
            if (EX_Shamt !== exp_shamt)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Shamt mismatch. Expected %b, got %b", test_name, exp_shamt, EX_Shamt); end
        end
    endtask

    // Function to compute expected EX_SignExtImm from ID_SignExtImm
    function automatic [31:0] compute_signextimm(input [16:0] id_signextimm);
        begin
            compute_signextimm = {{15{id_signextimm[16]}}, id_signextimm};
        end
    endfunction

    // Function to compute expected EX_LinkRegDst
    function automatic [1:0] compute_linkregdst(input bit link, input bit regdst);
        begin
            if (link)
                compute_linkregdst = 2'b10;
            else if (regdst)
                compute_linkregdst = 2'b01;
            else
                compute_linkregdst = 2'b00;
        end
    endfunction

    // Function to compute expected EX_Rd (bits 15:11 of sign-extended immediate)
    function automatic [4:0] compute_rd(input [16:0] id_signextimm);
        begin
            compute_rd = id_signextimm[15:11];
        end
    endfunction

    // Function to compute expected EX_Shamt (bits 10:6 of sign-extended immediate)
    function automatic [4:0] compute_shamt(input [16:0] id_signextimm);
        begin
            compute_shamt = id_signextimm[10:6];
        end
    endfunction

    // Task to run a single normal pass-through test
    task run_normal_test(
        input string       test_name,
        input bit          link,
        input bit          regdst,
        input bit          alusrcimm,
        input bit [4:0]    aluop,
        input bit          movn,
        input bit          movz,
        input bit          llsc,
        input bit          memread,
        input bit          memwrite,
        input bit          membyte,
        input bit          memhalf,
        input bit          memsignextend,
        input bit          left,
        input bit          right,
        input bit          regwrite,
        input bit          memtoreg,
        input bit          reverseendian,
        input bit [4:0]    rs,
        input bit [4:0]    rt,
        input bit          wantrsbyex,
        input bit          needrsbyex,
        input bit          wantrtbyex,
        input bit          needrtbyex,
        input bit          kernelmode,
        input bit [31:0]   restartpc,
        input bit          isbds,
        input bit          trap,
        input bit          trapcond,
        input bit          excanerr,
        input bit          mcanerr,
        input bit [31:0]   readdata1,
        input bit [31:0]   readdata2,
        input bit [16:0]   signextimm
    );
        reg [31:0] exp_signextimm;
        reg [1:0]  exp_linkregdst;
        reg [4:0]  exp_rd;
        reg [4:0]  exp_shamt;

        begin
            // Ensure control signals are deasserted for normal pass-through
            ID_Flush <= 1'b0;
            ID_Stall <= 1'b0;
            EX_Stall <= 1'b0;

            // Set ID inputs on negedge to avoid race with DUT sampling on posedge
            @(negedge clock);
            set_id_inputs(link, regdst, alusrcimm, aluop, movn, movz, llsc,
                          memread, memwrite, membyte, memhalf, memsignextend,
                          left, right, regwrite, memtoreg, reverseendian,
                          rs, rt, wantrsbyex, needrsbyex, wantrtbyex, needrtbyex,
                          kernelmode, restartpc, isbds, trap, trapcond,
                          excanerr, mcanerr, readdata1, readdata2, signextimm);

            // Wait for posedge clock to capture inputs into pipeline registers
            @(posedge clock);
            // Small delay to allow outputs to propagate
            #1;

            // Compute expected values
            exp_signextimm = compute_signextimm(signextimm);
            exp_linkregdst = compute_linkregdst(link, regdst);
            exp_rd         = compute_rd(signextimm);
            exp_shamt      = compute_shamt(signextimm);

            // Check outputs
            check_ex_outputs(test_name,
                             link, exp_linkregdst, alusrcimm, aluop,
                             movn, movz, llsc, memread, memwrite, membyte, memhalf,
                             memsignextend, left, right, regwrite, memtoreg, reverseendian,
                             rs, rt, wantrsbyex, needrsbyex, wantrtbyex, needrtbyex,
                             kernelmode, restartpc, isbds, trap, trapcond,
                             excanerr, mcanerr, readdata1, readdata2,
                             exp_signextimm, exp_rd, exp_shamt);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        clock = 1'b0;
        reset = 1'b0;
        ID_Flush  = 1'b0;
        ID_Stall  = 1'b0;
        EX_Stall  = 1'b0;

        // Apply reset with proper initialization
        apply_reset;

        // ------------------------------------------------------------
        // Scenario: normal_operation
        // Simple pass-through with minimal control signals asserted
        // ------------------------------------------------------------
        run_normal_test("normal_operation",
            1'b0, 1'b0, 1'b0, 5'b00000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            5'b00000, 5'b00000,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'h00000000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0,
            32'h00000000, 32'h00000000,
            17'b0_0000_0000_0000_0000
        );

        // ------------------------------------------------------------
        // Scenario: normal_with_data
        // Pass-through with non-zero data values
        // ------------------------------------------------------------
        run_normal_test("normal_with_data",
            1'b0, 1'b1, 1'b1, 5'b11111,
            1'b0, 1'b0, 1'b0,
            1'b1, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            1'b1, 1'b0, 1'b0,
            5'b10101, 5'b01010,
            1'b1, 1'b0, 1'b0, 1'b1,
            1'b1, 32'hDEADBEEF,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0,
            32'h12345678, 32'h9ABCDEF0,
            17'b1_1010_1010_1010_1010
        );

        // ------------------------------------------------------------
        // Scenario: normal_with_control
        // Pass-through with various control signals asserted
        // ------------------------------------------------------------
        run_normal_test("normal_with_control",
            1'b1, 1'b0, 1'b0, 5'b01010,
            1'b1, 1'b0, 1'b1,
            1'b0, 1'b1, 1'b1, 1'b0,
            1'b1, 1'b1, 1'b0,
            1'b0, 1'b1, 1'b1,
            5'b11111, 5'b00000,
            1'b0, 1'b1, 1'b1, 1'b0,
            1'b0, 32'hFFFFFFFF,
            1'b1, 1'b1, 1'b1,
            1'b1, 1'b1,
            32'h0000FFFF, 32'hFFFF0000,
            17'b0_0101_0101_0101_0101
        );

        // Additional corner case: all ones
        run_normal_test("all_ones",
            1'b1, 1'b1, 1'b1, 5'b11111,
            1'b1, 1'b1, 1'b1,
            1'b1, 1'b1, 1'b1, 1'b1,
            1'b1, 1'b1, 1'b1,
            1'b1, 1'b1, 1'b1,
            5'b11111, 5'b11111,
            1'b1, 1'b1, 1'b1, 1'b1,
            1'b1, 32'hFFFFFFFF,
            1'b1, 1'b1, 1'b1,
            1'b1, 1'b1,
            32'hFFFFFFFF, 32'hFFFFFFFF,
            17'b1_1111_1111_1111_1111
        );

        // Additional corner case: link with regdst=1 (link overrides)
        run_normal_test("link_override_regdst",
            1'b1, 1'b1, 1'b0, 5'b00000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            5'b00000, 5'b00000,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'h00000000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0,
            32'h00000000, 32'h00000000,
            17'b0_0000_0000_0000_0000
        );

        // Additional corner case: sign extension with positive value
        run_normal_test("signext_positive",
            1'b0, 1'b0, 1'b0, 5'b00000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            5'b00000, 5'b00000,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'h00000000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0,
            32'h00000000, 32'h00000000,
            17'b0_1111_1111_1111_1111
        );

        // Additional corner case: sign extension with negative value
        run_normal_test("signext_negative",
            1'b0, 1'b0, 1'b0, 5'b00000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            5'b00000, 5'b00000,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'h00000000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0,
            32'h00000000, 32'h00000000,
            17'b1_0000_0000_0000_0000
        );

        // All tests passed
        $display("PASS: [REQ_NORMAL_PASS_THROUGH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_EXTRACT_FIELDS =====
// Testbench for REQ_EXTRACT_FIELDS
// Verifies that EX_Rd and EX_Shamt are correctly extracted from EX_SignExtImm
// EX_Rd = EX_SignExtImm[15:11], EX_Shamt = EX_SignExtImm[10:6]

module tb_REQ_EXTRACT_FIELDS;
    reg __req_done = 1'b0;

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

    // Function to compute expected 32-bit sign-extended value from 17-bit input
    function automatic [31:0] sign_extend_17_to_32(input [16:0] val);
        sign_extend_17_to_32 = {{15{val[16]}}, val};
    endfunction

    // Function to extract expected EX_Rd from 17-bit ID_SignExtImm
    // EX_Rd = EX_SignExtImm[15:11], which corresponds to ID_SignExtImm[15:11]
    function automatic [4:0] expected_rd_from_imm(input [16:0] imm);
        expected_rd_from_imm = imm[15:11];
    endfunction

    // Function to extract expected EX_Shamt from 17-bit ID_SignExtImm
    // EX_Shamt = EX_SignExtImm[10:6], which corresponds to ID_SignExtImm[10:6]
    function automatic [4:0] expected_shamt_from_imm(input [16:0] imm);
        expected_shamt_from_imm = imm[10:6];
    endfunction

    // Task to drive a test vector and check results after one clock cycle
    task automatic drive_and_check(input [16:0] sign_ext_imm);
        reg [4:0]  exp_rd;
        reg [4:0]  exp_shamt;
        reg [31:0] exp_full;
        begin
            // Compute expected values from the input
            exp_rd    = expected_rd_from_imm(sign_ext_imm);
            exp_shamt = expected_shamt_from_imm(sign_ext_imm);
            exp_full  = sign_extend_17_to_32(sign_ext_imm);

            // Drive the input
            ID_SignExtImm = sign_ext_imm;

            // Wait for positive clock edge to latch
            @(posedge clock);

            // Allow a small delay for outputs to settle
            #1;

            // Check EX_Rd
            if (EX_Rd !== exp_rd) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Rd mismatch. Expected %b, got %b (ID_SignExtImm=%b)",
                       exp_rd, EX_Rd, sign_ext_imm); end
            end

            // Check EX_Shamt
            if (EX_Shamt !== exp_shamt) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Shamt mismatch. Expected %b, got %b (ID_SignExtImm=%b)",
                       exp_shamt, EX_Shamt, sign_ext_imm); end
            end

            // Check EX_SignExtImm full value
            if (EX_SignExtImm !== exp_full) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_SignExtImm mismatch. Expected %h, got %h (ID_SignExtImm=%b)",
                       exp_full, EX_SignExtImm, sign_ext_imm); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock and inputs
        clock = 1'b0;
        init_inputs();

        // Apply reset
        apply_reset();

        // After reset, drive some non-zero values to ensure DUT is active
        // and not in a flushed/stalled state that would zero outputs
        ID_RegWrite = 1'b1;  // Just to have some activity

        $display("=== Starting REQ_EXTRACT_FIELDS tests ===");

        // =============================================
        // Test 1: rd_field_nonzero
        // Set bits [15:11] to a non-zero pattern, shamt to zero
        // =============================================
        begin
            // Pattern: rd = 5'b10101 (0x15), shamt = 5'b00000
            // ID_SignExtImm[16] = 0, [15:11] = rd, [10:6] = shamt, [5:0] = 0
            $display("Test 1: rd_field_nonzero (rd=0x15, shamt=0x00)");
            drive_and_check(17'b0_10101_00000_000000);
        end

        // =============================================
        // Test 2: shamt_field_nonzero
        // Set bits [10:6] to a non-zero pattern, rd to zero
        // =============================================
        begin
            // Pattern: rd = 5'b00000, shamt = 5'b11001 (0x19)
            $display("Test 2: shamt_field_nonzero (rd=0x00, shamt=0x19)");
            drive_and_check(17'b0_00000_11001_000000);
        end

        // =============================================
        // Test 3: both_fields_zero
        // Set both rd and shamt to zero
        // =============================================
        begin
            // Pattern: rd = 5'b00000, shamt = 5'b00000
            $display("Test 3: both_fields_zero (rd=0x00, shamt=0x00)");
            drive_and_check(17'b0_00000_00000_000000);
        end

        // =============================================
        // Test 4: both_fields_nonzero
        // Additional corner: both fields have non-zero values
        // =============================================
        begin
            // Pattern: rd = 5'b11111, shamt = 5'b11111
            $display("Test 4: both_fields_nonzero (rd=0x1F, shamt=0x1F)");
            drive_and_check(17'b0_11111_11111_000000);
        end

        // =============================================
        // Test 5: Negative sign-extended value
        // Verify extraction works with sign bit set
        // =============================================
        begin
            // Pattern: sign bit = 1, rd = 5'b01010, shamt = 5'b10101
            $display("Test 5: negative_sign_extend (rd=0x0A, shamt=0x15)");
            drive_and_check(17'b1_01010_10101_000000);
        end

        // =============================================
        // Test 6: All ones pattern
        // =============================================
        begin
            // All ones
            $display("Test 6: all_ones (rd=0x1F, shamt=0x1F)");
            drive_and_check(17'h1FFFF);
        end

        // =============================================
        // Test 7: Verify that lower bits [5:0] do not affect extraction
        // =============================================
        begin
            // rd=5'b00110, shamt=5'b01001, lower bits all ones
            $display("Test 7: lower_bits_ones (rd=0x06, shamt=0x09)");
            drive_and_check(17'b0_00110_01001_111111);
        end

        // =============================================
        // Test 8: Alternating bit patterns
        // =============================================
        begin
            // rd=5'b10101, shamt=5'b01010, lower bits mixed
            $display("Test 8: alternating_pattern (rd=0x15, shamt=0x0A)");
            drive_and_check(17'b0_10101_01010_101010);
        end

        $display("PASS: [REQ_EXTRACT_FIELDS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module idex_stage_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_EX_STALL u_REQ_EX_STALL();
    tb_REQ_NORMAL_PASS_THROUGH u_REQ_NORMAL_PASS_THROUGH();
    tb_REQ_EXTRACT_FIELDS u_REQ_EXTRACT_FIELDS();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_EX_STALL.__req_done && u_REQ_NORMAL_PASS_THROUGH.__req_done && u_REQ_EXTRACT_FIELDS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
