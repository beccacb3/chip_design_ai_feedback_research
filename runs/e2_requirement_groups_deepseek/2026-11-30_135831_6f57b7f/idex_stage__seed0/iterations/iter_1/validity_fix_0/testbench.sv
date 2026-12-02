`timescale 1ns/1ps

module tb_IDEX_Stage;
    // Clock and reset
    reg clock = 0;
    reg reset = 0;
    
    // Control signals
    reg ID_Flush, ID_Stall, EX_Stall;
    
    // ID stage inputs
    reg ID_Link, ID_RegDst, ID_ALUSrcImm;
    reg [4:0] ID_ALUOp;
    reg ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite;
    reg ID_MemByte, ID_MemHalf, ID_MemSignExtend;
    reg ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
    reg [4:0] ID_Rs, ID_Rt;
    reg ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX;
    reg ID_KernelMode;
    reg [31:0] ID_RestartPC;
    reg ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
    reg [31:0] ID_ReadData1, ID_ReadData2;
    reg [16:0] ID_SignExtImm;
    
    // DUT outputs
    wire EX_Link;
    wire [1:0] EX_LinkRegDst;
    wire EX_ALUSrcImm;
    wire [4:0] EX_ALUOp;
    wire EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite;
    wire EX_MemByte, EX_MemHalf, EX_MemSignExtend;
    wire EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
    wire [4:0] EX_Rs, EX_Rt;
    wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX;
    wire EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
    wire [31:0] EX_ReadData1, EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0] EX_Rd, EX_Shamt;
    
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
    
    // Task to apply reset
    task apply_reset();
        begin
            reset = 1;
            ID_Flush = 0;
            ID_Stall = 0;
            EX_Stall = 0;
            @(negedge clock);
            @(negedge clock);
            reset = 0;
        end
    endtask
    
    // Task to set default inputs
    task set_default_inputs();
        begin
            ID_Flush = 0;
            ID_Stall = 0;
            EX_Stall = 0;
            ID_Link = 0;
            ID_RegDst = 0;
            ID_ALUSrcImm = 0;
            ID_ALUOp = 5'b0;
            ID_Movn = 0;
            ID_Movz = 0;
            ID_LLSC = 0;
            ID_MemRead = 0;
            ID_MemWrite = 0;
            ID_MemByte = 0;
            ID_MemHalf = 0;
            ID_MemSignExtend = 0;
            ID_Left = 0;
            ID_Right = 0;
            ID_RegWrite = 0;
            ID_MemtoReg = 0;
            ID_ReverseEndian = 0;
            ID_Rs = 5'b0;
            ID_Rt = 5'b0;
            ID_WantRsByEX = 0;
            ID_NeedRsByEX = 0;
            ID_WantRtByEX = 0;
            ID_NeedRtByEX = 0;
            ID_KernelMode = 0;
            ID_RestartPC = 32'b0;
            ID_IsBDS = 0;
            ID_Trap = 0;
            ID_TrapCond = 0;
            ID_EX_CanErr = 0;
            ID_M_CanErr = 0;
            ID_ReadData1 = 32'b0;
            ID_ReadData2 = 32'b0;
            ID_SignExtImm = 17'b0;
        end
    endtask
    
    // Task to check all outputs are zero
    task check_all_zero(input string test_name);
        begin
            if (EX_Link !== 0) $fatal(1, "[REQ_RESET] %s: EX_Link not zero", test_name);
            if (EX_LinkRegDst !== 2'b00) $fatal(1, "[REQ_RESET] %s: EX_LinkRegDst not zero", test_name);
            if (EX_ALUSrcImm !== 0) $fatal(1, "[REQ_RESET] %s: EX_ALUSrcImm not zero", test_name);
            if (EX_ALUOp !== 5'b0) $fatal(1, "[REQ_RESET] %s: EX_ALUOp not zero", test_name);
            if (EX_Movn !== 0) $fatal(1, "[REQ_RESET] %s: EX_Movn not zero", test_name);
            if (EX_Movz !== 0) $fatal(1, "[REQ_RESET] %s: EX_Movz not zero", test_name);
            if (EX_LLSC !== 0) $fatal(1, "[REQ_RESET] %s: EX_LLSC not zero", test_name);
            if (EX_MemRead !== 0) $fatal(1, "[REQ_RESET] %s: EX_MemRead not zero", test_name);
            if (EX_MemWrite !== 0) $fatal(1, "[REQ_RESET] %s: EX_MemWrite not zero", test_name);
            if (EX_MemByte !== 0) $fatal(1, "[REQ_RESET] %s: EX_MemByte not zero", test_name);
            if (EX_MemHalf !== 0) $fatal(1, "[REQ_RESET] %s: EX_MemHalf not zero", test_name);
            if (EX_MemSignExtend !== 0) $fatal(1, "[REQ_RESET] %s: EX_MemSignExtend not zero", test_name);
            if (EX_Left !== 0) $fatal(1, "[REQ_RESET] %s: EX_Left not zero", test_name);
            if (EX_Right !== 0) $fatal(1, "[REQ_RESET] %s: EX_Right not zero", test_name);
            if (EX_RegWrite !== 0) $fatal(1, "[REQ_RESET] %s: EX_RegWrite not zero", test_name);
            if (EX_MemtoReg !== 0) $fatal(1, "[REQ_RESET] %s: EX_MemtoReg not zero", test_name);
            if (EX_ReverseEndian !== 0) $fatal(1, "[REQ_RESET] %s: EX_ReverseEndian not zero", test_name);
            if (EX_Rs !== 5'b0) $fatal(1, "[REQ_RESET] %s: EX_Rs not zero", test_name);
            if (EX_Rt !== 5'b0) $fatal(1, "[REQ_RESET] %s: EX_Rt not zero", test_name);
            if (EX_WantRsByEX !== 0) $fatal(1, "[REQ_RESET] %s: EX_WantRsByEX not zero", test_name);
            if (EX_NeedRsByEX !== 0) $fatal(1, "[REQ_RESET] %s: EX_NeedRsByEX not zero", test_name);
            if (EX_WantRtByEX !== 0) $fatal(1, "[REQ_RESET] %s: EX_WantRtByEX not zero", test_name);
            if (EX_NeedRtByEX !== 0) $fatal(1, "[REQ_RESET] %s: EX_NeedRtByEX not zero", test_name);
            if (EX_KernelMode !== 0) $fatal(1, "[REQ_RESET] %s: EX_KernelMode not zero", test_name);
            if (EX_RestartPC !== 32'b0) $fatal(1, "[REQ_RESET] %s: EX_RestartPC not zero", test_name);
            if (EX_IsBDS !== 0) $fatal(1, "[REQ_RESET] %s: EX_IsBDS not zero", test_name);
            if (EX_Trap !== 0) $fatal(1, "[REQ_RESET] %s: EX_Trap not zero", test_name);
            if (EX_TrapCond !== 0) $fatal(1, "[REQ_RESET] %s: EX_TrapCond not zero", test_name);
            if (EX_EX_CanErr !== 0) $fatal(1, "[REQ_RESET] %s: EX_EX_CanErr not zero", test_name);
            if (EX_M_CanErr !== 0) $fatal(1, "[REQ_RESET] %s: EX_M_CanErr not zero", test_name);
            if (EX_ReadData1 !== 32'b0) $fatal(1, "[REQ_RESET] %s: EX_ReadData1 not zero", test_name);
            if (EX_ReadData2 !== 32'b0) $fatal(1, "[REQ_RESET] %s: EX_ReadData2 not zero", test_name);
            if (EX_SignExtImm !== 32'b0) $fatal(1, "[REQ_RESET] %s: EX_SignExtImm not zero", test_name);
            if (EX_Rd !== 5'b0) $fatal(1, "[REQ_RESET] %s: EX_Rd not zero", test_name);
            if (EX_Shamt !== 5'b0) $fatal(1, "[REQ_RESET] %s: EX_Shamt not zero", test_name);
        end
    endtask
    
    // Task to check normal pass-through
    task check_normal_pass(input string test_name);
        begin
            if (EX_Link !== ID_Link) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_Link mismatch", test_name);
            if (EX_ALUSrcImm !== ID_ALUSrcImm) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_ALUSrcImm mismatch", test_name);
            if (EX_ALUOp !== ID_ALUOp) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_ALUOp mismatch", test_name);
            if (EX_Movn !== ID_Movn) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_Movn mismatch", test_name);
            if (EX_Movz !== ID_Movz) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_Movz mismatch", test_name);
            if (EX_LLSC !== ID_LLSC) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_LLSC mismatch", test_name);
            if (EX_MemRead !== ID_MemRead) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_MemRead mismatch", test_name);
            if (EX_MemWrite !== ID_MemWrite) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_MemWrite mismatch", test_name);
            if (EX_MemByte !== ID_MemByte) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_MemByte mismatch", test_name);
            if (EX_MemHalf !== ID_MemHalf) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_MemHalf mismatch", test_name);
            if (EX_MemSignExtend !== ID_MemSignExtend) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_MemSignExtend mismatch", test_name);
            if (EX_Left !== ID_Left) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_Left mismatch", test_name);
            if (EX_Right !== ID_Right) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_Right mismatch", test_name);
            if (EX_RegWrite !== ID_RegWrite) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_RegWrite mismatch", test_name);
            if (EX_MemtoReg !== ID_MemtoReg) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_MemtoReg mismatch", test_name);
            if (EX_ReverseEndian !== ID_ReverseEndian) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_ReverseEndian mismatch", test_name);
            if (EX_Rs !== ID_Rs) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_Rs mismatch", test_name);
            if (EX_Rt !== ID_Rt) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_Rt mismatch", test_name);
            if (EX_WantRsByEX !== ID_WantRsByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_WantRsByEX mismatch", test_name);
            if (EX_NeedRsByEX !== ID_NeedRsByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_NeedRsByEX mismatch", test_name);
            if (EX_WantRtByEX !== ID_WantRtByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_WantRtByEX mismatch", test_name);
            if (EX_NeedRtByEX !== ID_NeedRtByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_NeedRtByEX mismatch", test_name);
            if (EX_KernelMode !== ID_KernelMode) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_KernelMode mismatch", test_name);
            if (EX_RestartPC !== ID_RestartPC) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_RestartPC mismatch", test_name);
            if (EX_IsBDS !== ID_IsBDS) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_IsBDS mismatch", test_name);
            if (EX_Trap !== ID_Trap) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_Trap mismatch", test_name);
            if (EX_TrapCond !== ID_TrapCond) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_TrapCond mismatch", test_name);
            if (EX_EX_CanErr !== ID_EX_CanErr) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_EX_CanErr mismatch", test_name);
            if (EX_M_CanErr !== ID_M_CanErr) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_M_CanErr mismatch", test_name);
            if (EX_ReadData1 !== ID_ReadData1) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_ReadData1 mismatch", test_name);
            if (EX_ReadData2 !== ID_ReadData2) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] %s: EX_ReadData2 mismatch", test_name);
        end
    endtask
    
    // Task to check ID_Stall/ID_Flush behavior
    task check_id_stall_flush(input string test_name);
        begin
            // Signals that should be cleared
            if (EX_ALUOp !== 5'b0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_ALUOp not cleared", test_name);
            if (EX_MemRead !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_MemRead not cleared", test_name);
            if (EX_MemWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_MemWrite not cleared", test_name);
            if (EX_RegWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_RegWrite not cleared", test_name);
            if (EX_Trap !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_Trap not cleared", test_name);
            if (EX_EX_CanErr !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_EX_CanErr not cleared", test_name);
            if (EX_M_CanErr !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_M_CanErr not cleared", test_name);
            if (EX_WantRsByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_WantRsByEX not cleared", test_name);
            if (EX_NeedRsByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_NeedRsByEX not cleared", test_name);
            if (EX_WantRtByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_WantRtByEX not cleared", test_name);
            if (EX_NeedRtByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_NeedRtByEX not cleared", test_name);
            
            // Signals that should still pass through
            if (EX_Link !== ID_Link) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_Link mismatch", test_name);
            if (EX_ALUSrcImm !== ID_ALUSrcImm) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_ALUSrcImm mismatch", test_name);
            if (EX_Movn !== ID_Movn) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_Movn mismatch", test_name);
            if (EX_Movz !== ID_Movz) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_Movz mismatch", test_name);
            if (EX_LLSC !== ID_LLSC) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_LLSC mismatch", test_name);
            if (EX_MemByte !== ID_MemByte) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_MemByte mismatch", test_name);
            if (EX_MemHalf !== ID_MemHalf) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_MemHalf mismatch", test_name);
            if (EX_MemSignExtend !== ID_MemSignExtend) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_MemSignExtend mismatch", test_name);
            if (EX_Left !== ID_Left) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_Left mismatch", test_name);
            if (EX_Right !== ID_Right) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_Right mismatch", test_name);
            if (EX_MemtoReg !== ID_MemtoReg) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_MemtoReg mismatch", test_name);
            if (EX_ReverseEndian !== ID_ReverseEndian) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_ReverseEndian mismatch", test_name);
            if (EX_Rs !== ID_Rs) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_Rs mismatch", test_name);
            if (EX_Rt !== ID_Rt) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_Rt mismatch", test_name);
            if (EX_KernelMode !== ID_KernelMode) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_KernelMode mismatch", test_name);
            if (EX_RestartPC !== ID_RestartPC) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_RestartPC mismatch", test_name);
            if (EX_IsBDS !== ID_IsBDS) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_IsBDS mismatch", test_name);
            if (EX_TrapCond !== ID_TrapCond) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_TrapCond mismatch", test_name);
            if (EX_ReadData1 !== ID_ReadData1) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_ReadData1 mismatch", test_name);
            if (EX_ReadData2 !== ID_ReadData2) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] %s: EX_ReadData2 mismatch", test_name);
        end
    endtask
    
    // Task to check EX_Stall behavior
    task check_ex_stall(input string test_name, input [31:0] expected_data1, input [31:0] expected_data2);
        begin
            if (EX_ReadData1 !== expected_data1) $fatal(1, "[REQ_EX_STALL] %s: EX_ReadData1 changed", test_name);
            if (EX_ReadData2 !== expected_data2) $fatal(1, "[REQ_EX_STALL] %s: EX_ReadData2 changed", test_name);
            if (EX_ALUOp !== 5'b01010) $fatal(1, "[REQ_EX_STALL] %s: EX_ALUOp changed", test_name);
            if (EX_RegWrite !== 1) $fatal(1, "[REQ_EX_STALL] %s: EX_RegWrite changed", test_name);
            if (EX_MemRead !== 1) $fatal(1, "[REQ_EX_STALL] %s: EX_MemRead changed", test_name);
        end
    endtask
    
    // Test variables
    integer i;
    
    initial begin
        // Initialize
        set_default_inputs();
        apply_reset();
        
        // ========== REQ_RESET tests ==========
        // Test 1: reset_active
        set_default_inputs();
        ID_Link = 1; ID_RegDst = 1; ID_ALUOp = 5'b10101; ID_MemRead = 1;
        ID_RegWrite = 1; ID_Rs = 5'b00001; ID_Rt = 5'b00010;
        ID_ReadData1 = 32'hDEADBEEF; ID_ReadData2 = 32'hCAFEBABE;
        ID_SignExtImm = 17'b1_0000_0000_0000_0000;
        reset = 1;
        @(negedge clock);
        @(negedge clock);
        check_all_zero("reset_active");
        reset = 0;
        @(negedge clock);
        
        // Test 2: reset_with_stall
        set_default_inputs();
        ID_Link = 1; ID_ALUOp = 5'b10101; ID_MemRead = 1;
        ID_ReadData1 = 32'hDEADBEEF;
        reset = 1; EX_Stall = 1;
        @(negedge clock);
        @(negedge clock);
        check_all_zero("reset_with_stall");
        reset = 0; EX_Stall = 0;
        @(negedge clock);
        
        // Test 3: reset_with_flush
        set_default_inputs();
        ID_Link = 1; ID_ALUOp = 5'b10101; ID_MemRead = 1;
        ID_ReadData1 = 32'hDEADBEEF;
        reset = 1; ID_Flush = 1;
        @(negedge clock);
        @(negedge clock);
        check_all_zero("reset_with_flush");
        reset = 0; ID_Flush = 0;
        @(negedge clock);
        
        // ========== REQ_NORMAL_PASS_THROUGH tests ==========
        // Test 4: normal_operation
        set_default_inputs();
        ID_Link = 1; ID_RegDst = 1; ID_ALUSrcImm = 1;
        ID_ALUOp = 5'b01010; ID_Movn = 1; ID_Movz = 0;
        ID_LLSC = 1; ID_MemRead = 1; ID_MemWrite = 0;
        ID_MemByte = 1; ID_MemHalf = 0; ID_MemSignExtend = 1;
        ID_Left = 1; ID_Right = 0; ID_RegWrite = 1;
        ID_MemtoReg = 1; ID_ReverseEndian = 0;
        ID_Rs = 5'b00001; ID_Rt = 5'b00010;
        ID_WantRsByEX = 1; ID_NeedRsByEX = 0;
        ID_WantRtByEX = 1; ID_NeedRtByEX = 0;
        ID_KernelMode = 1; ID_RestartPC = 32'h80000000;
        ID_IsBDS = 1; ID_Trap = 1; ID_TrapCond = 1;
        ID_EX_CanErr = 1; ID_M_CanErr = 0;
        ID_ReadData1 = 32'h11111111; ID_ReadData2 = 32'h22222222;
        ID_SignExtImm = 17'b0_0000_0000_0000_0001;
        @(negedge clock);
        @(negedge clock);
        check_normal_pass("normal_operation");
        @(negedge clock);
        
        // Test 5: normal_with_data
        set_default_inputs();
        ID_ReadData1 = 32'hAAAAAAAA; ID_ReadData2 = 32'hBBBBBBBB;
        ID_Rs = 5'b10101; ID_Rt = 5'b01010;
        ID_RestartPC = 32'h12345678;
        ID_SignExtImm = 17'b0_0000_0000_0000_0000;
        @(negedge clock);
        @(negedge clock);
        check_normal_pass("normal_with_data");
        @(negedge clock);
        
        // Test 6: normal_with_control
        set_default_inputs();
        ID_Link = 1; ID_RegDst = 1; ID_ALUSrcImm = 1;
        ID_ALUOp = 5'b11111; ID_Movn = 1; ID_Movz = 1;
        ID_LLSC = 1; ID_MemRead = 1; ID_MemWrite = 1;
        ID_MemByte = 1; ID_MemHalf = 1; ID_MemSignExtend = 1;
        ID_Left = 1; ID_Right = 1; ID_RegWrite = 1;
        ID_MemtoReg = 1; ID_ReverseEndian = 1;
        ID_WantRsByEX = 1; ID_NeedRsByEX = 1;
        ID_WantRtByEX = 1; ID_NeedRtByEX = 1;
        ID_KernelMode = 1; ID_IsBDS = 1;
        ID_Trap = 1; ID_TrapCond = 1;
        ID_EX_CanErr = 1; ID_M_CanErr = 1;
        @(negedge clock);
        @(negedge clock);
        check_normal_pass("normal_with_control");
        @(negedge clock);
        
        // ========== REQ_EX_STALL tests ==========
        // Test 7: ex_stall_active
        set_default_inputs();
        ID_ALUOp = 5'b01010; ID_RegWrite = 1; ID_MemRead = 1;
        ID_ReadData1 = 32'h11111111; ID_ReadData2 = 32'h22222222;
        @(negedge clock);
        @(negedge clock);
        // Now stall
        EX_Stall = 1;
        ID_ALUOp = 5'b00000; ID_RegWrite = 0; ID_MemRead = 0;
        ID_ReadData1 = 32'h33333333; ID_ReadData2 = 32'h44444444;
        @(negedge clock);
        @(negedge clock);
        check_ex_stall("ex_stall_active", 32'h11111111, 32'h22222222);
        EX_Stall = 0;
        @(negedge clock);
        
        // Test 8: ex_stall_with_id_stall
        set_default_inputs();
        ID_ALUOp = 5'b01010; ID_RegWrite = 1; ID_MemRead = 1;
        ID_ReadData1 = 32'h11111111; ID_ReadData2 = 32'h22222222;
        @(negedge clock);
        @(negedge clock);
        EX_Stall = 1; ID_Stall = 1;
        ID_ALUOp = 5'b00000; ID_RegWrite = 0; ID_MemRead = 0;
        ID_ReadData1 = 32'h33333333; ID_ReadData2 = 32'h44444444;
        @(negedge clock);
        @(negedge clock);
        check_ex_stall("ex_stall_with_id_stall", 32'h11111111, 32'h22222222);
        EX_Stall = 0; ID_Stall = 0;
        @(negedge clock);
        
        // Test 9: ex_stall_with_flush
        set_default_inputs();
        ID_ALUOp = 5'b01010; ID_RegWrite = 1; ID_MemRead = 1;
        ID_ReadData1 = 32'h11111111; ID_ReadData2 = 32'h22222222;
        @(negedge clock);
        @(negedge clock);
        EX_Stall = 1; ID_Flush = 1;
        ID_ALUOp = 5'b00000; ID_RegWrite = 0; ID_MemRead = 0;
        ID_ReadData1 = 32'h33333333; ID_ReadData2 = 32'h44444444;
        @(negedge clock);
        @(negedge clock);
        check_ex_stall("ex_stall_with_flush", 32'h11111111, 32'h22222222);
        EX_Stall = 0; ID_Flush = 0;
        @(negedge clock);
        
        // Test 10: stall_with_changed_operand
        set_default_inputs();
        ID_ALUOp = 5'b01010; ID_RegWrite = 1; ID_MemRead = 1;
        ID_ReadData1 = 32'h11111111; ID_ReadData2 = 32'h22222222;
        @(negedge clock);
        @(negedge clock);
        EX_Stall = 1;
        ID_ReadData1 = 32'h33333333; ID_ReadData2 = 32'h44444444;
        @(negedge clock);
        @(negedge clock);
        check_ex_stall("stall_with_changed_operand", 32'h11111111, 32'h22222222);
        EX_Stall = 0;
        @(negedge clock);
        
        // ========== REQ_ID_STALL_OR_FLUSH tests ==========
        // Test 11: id_stall_active
        set_default_inputs();
        ID_Link = 1; ID_RegDst = 1; ID_ALUSrcImm = 1;
        ID_ALUOp = 5'b01010; ID_Movn = 1; ID_Movz = 1;
        ID_LLSC = 1; ID_MemRead = 1; ID_MemWrite = 1;
        ID_MemByte = 1; ID_MemHalf = 1; ID_MemSignExtend = 1;
        ID_Left = 1; ID_Right = 1; ID_RegWrite = 1;
        ID_MemtoReg = 1; ID_ReverseEndian = 1;
        ID_Rs = 5'b00001; ID_Rt = 5'b00010;
        ID_WantRsByEX = 1; ID_NeedRsByEX = 1;
        ID_WantRtByEX = 1; ID_NeedRtByEX = 1;
        ID_KernelMode = 1; ID_RestartPC = 32'h80000000;
        ID_IsBDS = 1; ID_Trap = 1; ID_TrapCond = 1;
        ID_EX_CanErr = 1; ID_M_CanErr = 1;
        ID_ReadData1 = 32'h11111111; ID_ReadData2 = 32'h22222222;
        ID_SignExtImm = 17'b0_0000_0000_0000_0001;
        ID_Stall = 1;
        @(negedge clock);
        @(negedge clock);
        check_id_stall_flush("id_stall_active");
        ID_Stall = 0;
        @(negedge clock);
        
        // Test 12: id_flush_active
        set_default_inputs();
        ID_Link = 1; ID_RegDst = 1; ID_ALUSrcImm = 1;
        ID_ALUOp = 5'b01010; ID_Movn = 1; ID_Movz = 1;
        ID_LLSC = 1; ID_MemRead = 1; ID_MemWrite = 1;
        ID_MemByte = 1; ID_MemHalf = 1; ID_MemSignExtend = 1;
        ID_Left = 1; ID_Right = 1; ID_RegWrite = 1;
        ID_MemtoReg = 1; ID_ReverseEndian = 1;
        ID_Rs = 5'b00001; ID_Rt = 5'b00010;
        ID_WantRsByEX = 1; ID_NeedRsByEX = 1;
        ID_WantRtByEX = 1; ID_NeedRtByEX = 1;
        ID_KernelMode = 1; ID_RestartPC = 32'h80000000;
        ID_IsBDS = 1; ID_Trap = 1; ID_TrapCond = 1;
        ID_EX_CanErr = 1; ID_M_CanErr = 1;
        ID_ReadData1 = 32'h11111111; ID_ReadData2 = 32'h22222222;
        ID_SignExtImm = 17'b0_0000_0000_0000_0001;
        ID_Flush = 1;
        @(negedge clock);
        @(negedge clock);
        check_id_stall_flush("id_flush_active");
        ID_Flush = 0;
        @(negedge clock);
        
        // Test 13: id_stall_with_aluop
        set_default_inputs();
        ID_ALUOp = 5'b10101; ID_RegWrite = 1; ID_MemRead = 1;
        ID_Link = 1; ID_Rs = 5'b00001; ID_Rt = 5'b00010;
        ID_ReadData1 = 32'h11111111; ID_ReadData2 = 32'h22222222;
        ID_Stall = 1;
        @(negedge clock);
        @(negedge clock);
        check_id_stall_flush("id_stall_with_aluop");
        ID_Stall = 0;
        @(negedge clock);
        
        // Test 14: id_flush_with_memread
        set_default_inputs();
        ID_ALUOp = 5'b10101; ID_RegWrite = 1; ID_MemRead = 1;
        ID_Link = 1; ID_Rs = 5'b00001; ID_Rt = 5'b00010;
        ID_ReadData1 = 32'h11111111; ID_ReadData2 = 32'h22222222;
        ID_Flush = 1;
        @(negedge clock);
        @(negedge clock);
        check_id_stall_flush("id_flush_with_memread");
        ID_Flush = 0;
        @(negedge clock);
        
        // Test 15: stall_with_register_write
        set_default_inputs();
        ID_ALUOp = 5'b10101; ID_RegWrite = 1; ID_MemRead = 1;
        ID_Link = 1; ID_Rs = 5'b00001; ID_Rt = 5'b00010;
        ID_ReadData1 = 32'h11111111; ID_ReadData2 = 32'h22222222;
        ID_Stall = 1;
        @(negedge clock);
        @(negedge clock);
        check_id_stall_flush("stall_with_register_write");
        ID_Stall = 0;
        @(negedge clock);
        
        // Test 16: flush_with_memory_write
        set_default_inputs();
        ID_ALUOp = 5'b10101; ID_RegWrite = 1; ID_MemRead = 1;
        ID_Link = 1; ID_Rs = 5'b00001; ID_Rt = 5'b00010;
        ID_ReadData1 = 32'h11111111; ID_ReadData2 = 32'h22222222;
        ID_Flush = 1;
        @(negedge clock);
        @(negedge clock);
        check_id_stall_flush("flush_with_memory_write");
        ID_Flush = 0;
        @(negedge clock);
        
        // ========== REQ_SIGN_EXTEND_IMMEDIATE tests ==========
        // Test 17: positive_immediate
        set_default_inputs();
        ID_SignExtImm = 17'b0_0000_0000_0000_0001;
        @(negedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== 32'h00000001) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] positive_immediate: EX_SignExtImm mismatch");
        @(negedge clock);
        
        // Test 18: negative_immediate
        set_default_inputs();
        ID_SignExtImm = 17'b1_0000_0000_0000_0001;
        @(negedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== 32'hFFFF0001) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] negative_immediate: EX_SignExtImm mismatch");
        @(negedge clock);
        
        // Test 19: zero_immediate
        set_default_inputs();
        ID_SignExtImm = 17'b0_0000_0000_0000_0000;
        @(negedge clock);
        @(negedge clock);
        if (EX_SignExtImm !== 32'h00000000) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] zero_immediate: EX_SignExtImm mismatch");
        @(negedge clock);
        
        // ========== REQ_LINK_REG_DST tests ==========
        // Test 20: link_operation
        set_default_inputs();
        ID_Link = 1; ID_RegDst = 0;
        @(negedge clock);
        @(negedge clock);
        if (EX_LinkRegDst !== 2'b10) $fatal(1, "[REQ_LINK_REG_DST] link_operation: EX_LinkRegDst mismatch");
        @(negedge clock);
        
        // Test 21: rd_destination
        set_default_inputs();
        ID_Link = 0; ID_RegDst = 1;
        @(negedge clock);
        @(negedge clock);
        if (EX_LinkRegDst !== 2'b01) $fatal(1, "[REQ_LINK_REG_DST] rd_destination: EX_LinkRegDst mismatch");
        @(negedge clock);
        
        // Test 22: rt_destination
        set_default_inputs();
        ID_Link = 0; ID_RegDst = 0;
        @(negedge clock);
        @(negedge clock);
        if (EX_LinkRegDst !== 2'b00) $fatal(1, "[REQ_LINK_REG_DST] rt_destination: EX_LinkRegDst mismatch");
        @(negedge clock);
        
        // ========== REQ_EXTRACT_FIELDS tests ==========
        // Test 23: rd_field_nonzero
        set_default_inputs();
        ID_SignExtImm = 17'b0_0000_0000_0000_0000;
        // Set bits [15:11] to 5'b10101
        ID_SignExtImm[15:11] = 5'b10101;
        @(negedge clock);
        @(negedge clock);
        if (EX_Rd !== 5'b10101) $fatal(1, "[REQ_EXTRACT_FIELDS] rd_field_nonzero: EX_Rd mismatch");
        @(negedge clock);
        
        // Test 24: shamt_field_nonzero
        set_default_inputs();
        ID_SignExtImm = 17'b0_0000_0000_0000_0000;
        // Set bits [10:6] to 5'b01010
        ID_SignExtImm[10:6] = 5'b01010;
        @(negedge clock);
        @(negedge clock);
        if (EX_Shamt !== 5'b01010) $fatal(1, "[REQ_EXTRACT_FIELDS] shamt_field_nonzero: EX_Shamt mismatch");
        @(negedge clock);
        
        // Test 25: both_fields_zero
        set_default_inputs();
        ID_SignExtImm = 17'b0_0000_0000_0000_0000;
        @(negedge clock);
        @(negedge clock);
        if (EX_Rd !== 5'b0) $fatal(1, "[REQ_EXTRACT_FIELDS] both_fields_zero: EX_Rd mismatch");
        if (EX_Shamt !== 5'b0) $fatal(1, "[REQ_EXTRACT_FIELDS] both_fields_zero: EX_Shamt mismatch");
        @(negedge clock);
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Monitor for unexpected X states
    always @(posedge clock) begin
        if (reset === 1'bx) $fatal(1, "Reset signal is X");
        if (ID_Flush === 1'bx) $fatal(1, "ID_Flush signal is X");
        if (ID_Stall === 1'bx) $fatal(1, "ID_Stall signal is X");
        if (EX_Stall === 1'bx) $fatal(1, "EX_Stall signal is X");
    end
    
endmodule
