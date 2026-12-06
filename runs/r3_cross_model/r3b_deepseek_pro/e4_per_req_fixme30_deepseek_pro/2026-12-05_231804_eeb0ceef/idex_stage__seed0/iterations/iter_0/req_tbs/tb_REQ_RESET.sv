// Testbench for IDEX_Stage - REQ_RESET verification
// Focus: Verify reset behavior clears all pipeline registers and outputs
// regardless of stall or flush conditions.

`timescale 1ns / 1ps

module tb_REQ_RESET;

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
            $fatal(1, "FAIL: [REQ_RESET] EX_Link is not zero after reset");
        if (EX_LinkRegDst !== 2'b00)
            $fatal(1, "FAIL: [REQ_RESET] EX_LinkRegDst is not zero after reset");
        if (EX_ALUSrcImm !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_ALUSrcImm is not zero after reset");
        if (EX_ALUOp !== 5'h00)
            $fatal(1, "FAIL: [REQ_RESET] EX_ALUOp is not zero after reset");
        if (EX_Movn !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_Movn is not zero after reset");
        if (EX_Movz !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_Movz is not zero after reset");
        if (EX_LLSC !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_LLSC is not zero after reset");
        if (EX_MemRead !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_MemRead is not zero after reset");
        if (EX_MemWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_MemWrite is not zero after reset");
        if (EX_MemByte !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_MemByte is not zero after reset");
        if (EX_MemHalf !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_MemHalf is not zero after reset");
        if (EX_MemSignExtend !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_MemSignExtend is not zero after reset");
        if (EX_Left !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_Left is not zero after reset");
        if (EX_Right !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_Right is not zero after reset");
        if (EX_RegWrite !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_RegWrite is not zero after reset");
        if (EX_MemtoReg !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_MemtoReg is not zero after reset");
        if (EX_ReverseEndian !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_ReverseEndian is not zero after reset");
        if (EX_Rs !== 5'h00)
            $fatal(1, "FAIL: [REQ_RESET] EX_Rs is not zero after reset");
        if (EX_Rt !== 5'h00)
            $fatal(1, "FAIL: [REQ_RESET] EX_Rt is not zero after reset");
        if (EX_WantRsByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_WantRsByEX is not zero after reset");
        if (EX_NeedRsByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_NeedRsByEX is not zero after reset");
        if (EX_WantRtByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_WantRtByEX is not zero after reset");
        if (EX_NeedRtByEX !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_NeedRtByEX is not zero after reset");
        if (EX_KernelMode !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_KernelMode is not zero after reset");
        if (EX_RestartPC !== 32'h00000000)
            $fatal(1, "FAIL: [REQ_RESET] EX_RestartPC is not zero after reset");
        if (EX_IsBDS !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_IsBDS is not zero after reset");
        if (EX_Trap !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_Trap is not zero after reset");
        if (EX_TrapCond !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_TrapCond is not zero after reset");
        if (EX_EX_CanErr !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_EX_CanErr is not zero after reset");
        if (EX_M_CanErr !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET] EX_M_CanErr is not zero after reset");
        if (EX_ReadData1 !== 32'h00000000)
            $fatal(1, "FAIL: [REQ_RESET] EX_ReadData1 is not zero after reset");
        if (EX_ReadData2 !== 32'h00000000)
            $fatal(1, "FAIL: [REQ_RESET] EX_ReadData2 is not zero after reset");
        if (EX_SignExtImm !== 32'h00000000)
            $fatal(1, "FAIL: [REQ_RESET] EX_SignExtImm is not zero after reset");
        if (EX_Rd !== 5'h00)
            $fatal(1, "FAIL: [REQ_RESET] EX_Rd is not zero after reset");
        if (EX_Shamt !== 5'h00)
            $fatal(1, "FAIL: [REQ_RESET] EX_Shamt is not zero after reset");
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
            $fatal(1, "FAIL: [REQ_RESET] Pre-reset state not loaded correctly");
        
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
        $finish;
    end

endmodule
