`timescale 1ns/1ps

module tb_IDEX_Stage;

// Clock generation
reg clock = 0;
always #5 clock = ~clock;

// DUT inputs
reg reset;
reg ID_Flush;
reg ID_Stall;
reg EX_Stall;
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

// DUT outputs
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

// Testbench local variables
integer test_count = 0;
reg [31:0] expected_signext;
reg [4:0] expected_rd, expected_shamt;
reg [1:0] expected_linkregdst;
reg [31:0] saved_rd1, saved_rd2;
reg [4:0] saved_aluop;
reg saved_memread, saved_memwrite, saved_regwrite;
reg expected_ex_regdst;

// Task to initialize all inputs to zero
task init_inputs;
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
    expected_ex_regdst = 0;
end
endtask

// Task to set all inputs to non-zero values
task set_all_inputs;
begin
    ID_Link = 1;
    ID_RegDst = 1;
    ID_ALUSrcImm = 1;
    ID_ALUOp = 5'b10101;
    ID_Movn = 1;
    ID_Movz = 1;
    ID_LLSC = 1;
    ID_MemRead = 1;
    ID_MemWrite = 1;
    ID_MemByte = 1;
    ID_MemHalf = 1;
    ID_MemSignExtend = 1;
    ID_Left = 1;
    ID_Right = 1;
    ID_RegWrite = 1;
    ID_MemtoReg = 1;
    ID_ReverseEndian = 1;
    ID_Rs = 5'b10101;
    ID_Rt = 5'b01010;
    ID_WantRsByEX = 1;
    ID_NeedRsByEX = 1;
    ID_WantRtByEX = 1;
    ID_NeedRtByEX = 1;
    ID_KernelMode = 1;
    ID_RestartPC = 32'hDEADBEEF;
    ID_IsBDS = 1;
    ID_Trap = 1;
    ID_TrapCond = 1;
    ID_EX_CanErr = 1;
    ID_M_CanErr = 1;
    ID_ReadData1 = 32'h12345678;
    ID_ReadData2 = 32'h9ABCDEF0;
    ID_SignExtImm = 17'b1_0101_0101_0101_0101;
    expected_ex_regdst = ID_RegDst;
end
endtask

// Task to check all outputs are zero
task check_all_zero;
begin
    if (EX_Link !== 0) $fatal(1, "[REQ_RESET] EX_Link not zero");
    if (EX_ALUSrcImm !== 0) $fatal(1, "[REQ_RESET] EX_ALUSrcImm not zero");
    if (EX_ALUOp !== 5'b0) $fatal(1, "[REQ_RESET] EX_ALUOp not zero");
    if (EX_Movn !== 0) $fatal(1, "[REQ_RESET] EX_Movn not zero");
    if (EX_Movz !== 0) $fatal(1, "[REQ_RESET] EX_Movz not zero");
    if (EX_LLSC !== 0) $fatal(1, "[REQ_RESET] EX_LLSC not zero");
    if (EX_MemRead !== 0) $fatal(1, "[REQ_RESET] EX_MemRead not zero");
    if (EX_MemWrite !== 0) $fatal(1, "[REQ_RESET] EX_MemWrite not zero");
    if (EX_MemByte !== 0) $fatal(1, "[REQ_RESET] EX_MemByte not zero");
    if (EX_MemHalf !== 0) $fatal(1, "[REQ_RESET] EX_MemHalf not zero");
    if (EX_MemSignExtend !== 0) $fatal(1, "[REQ_RESET] EX_MemSignExtend not zero");
    if (EX_Left !== 0) $fatal(1, "[REQ_RESET] EX_Left not zero");
    if (EX_Right !== 0) $fatal(1, "[REQ_RESET] EX_Right not zero");
    if (EX_RegWrite !== 0) $fatal(1, "[REQ_RESET] EX_RegWrite not zero");
    if (EX_MemtoReg !== 0) $fatal(1, "[REQ_RESET] EX_MemtoReg not zero");
    if (EX_ReverseEndian !== 0) $fatal(1, "[REQ_RESET] EX_ReverseEndian not zero");
    if (EX_Rs !== 5'b0) $fatal(1, "[REQ_RESET] EX_Rs not zero");
    if (EX_Rt !== 5'b0) $fatal(1, "[REQ_RESET] EX_Rt not zero");
    if (EX_WantRsByEX !== 0) $fatal(1, "[REQ_RESET] EX_WantRsByEX not zero");
    if (EX_NeedRsByEX !== 0) $fatal(1, "[REQ_RESET] EX_NeedRsByEX not zero");
    if (EX_WantRtByEX !== 0) $fatal(1, "[REQ_RESET] EX_WantRtByEX not zero");
    if (EX_NeedRtByEX !== 0) $fatal(1, "[REQ_RESET] EX_NeedRtByEX not zero");
    if (EX_KernelMode !== 0) $fatal(1, "[REQ_RESET] EX_KernelMode not zero");
    if (EX_RestartPC !== 32'b0) $fatal(1, "[REQ_RESET] EX_RestartPC not zero");
    if (EX_IsBDS !== 0) $fatal(1, "[REQ_RESET] EX_IsBDS not zero");
    if (EX_Trap !== 0) $fatal(1, "[REQ_RESET] EX_Trap not zero");
    if (EX_TrapCond !== 0) $fatal(1, "[REQ_RESET] EX_TrapCond not zero");
    if (EX_EX_CanErr !== 0) $fatal(1, "[REQ_RESET] EX_EX_CanErr not zero");
    if (EX_M_CanErr !== 0) $fatal(1, "[REQ_RESET] EX_M_CanErr not zero");
    if (EX_ReadData1 !== 32'b0) $fatal(1, "[REQ_RESET] EX_ReadData1 not zero");
    if (EX_ReadData2 !== 32'b0) $fatal(1, "[REQ_RESET] EX_ReadData2 not zero");
    if (EX_SignExtImm !== 32'b0) $fatal(1, "[REQ_RESET] EX_SignExtImm not zero");
    if (EX_Rd !== 5'b0) $fatal(1, "[REQ_RESET] EX_Rd not zero");
    if (EX_Shamt !== 5'b0) $fatal(1, "[REQ_RESET] EX_Shamt not zero");
    if (EX_LinkRegDst !== 2'b0) $fatal(1, "[REQ_RESET] EX_LinkRegDst not zero");
end
endtask

// Task to check normal pass-through
task check_normal_pass;
begin
    if (EX_Link !== ID_Link) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Link mismatch");
    if (EX_ALUSrcImm !== ID_ALUSrcImm) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ALUSrcImm mismatch");
    if (EX_ALUOp !== ID_ALUOp) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ALUOp mismatch");
    if (EX_Movn !== ID_Movn) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Movn mismatch");
    if (EX_Movz !== ID_Movz) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Movz mismatch");
    if (EX_LLSC !== ID_LLSC) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_LLSC mismatch");
    if (EX_MemRead !== ID_MemRead) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemRead mismatch");
    if (EX_MemWrite !== ID_MemWrite) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemWrite mismatch");
    if (EX_MemByte !== ID_MemByte) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemByte mismatch");
    if (EX_MemHalf !== ID_MemHalf) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemHalf mismatch");
    if (EX_MemSignExtend !== ID_MemSignExtend) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemSignExtend mismatch");
    if (EX_Left !== ID_Left) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Left mismatch");
    if (EX_Right !== ID_Right) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Right mismatch");
    if (EX_RegWrite !== ID_RegWrite) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_RegWrite mismatch");
    if (EX_MemtoReg !== ID_MemtoReg) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_MemtoReg mismatch");
    if (EX_ReverseEndian !== ID_ReverseEndian) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ReverseEndian mismatch");
    if (EX_Rs !== ID_Rs) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Rs mismatch");
    if (EX_Rt !== ID_Rt) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Rt mismatch");
    if (EX_WantRsByEX !== ID_WantRsByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_WantRsByEX mismatch");
    if (EX_NeedRsByEX !== ID_NeedRsByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_NeedRsByEX mismatch");
    if (EX_WantRtByEX !== ID_WantRtByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_WantRtByEX mismatch");
    if (EX_NeedRtByEX !== ID_NeedRtByEX) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_NeedRtByEX mismatch");
    if (EX_KernelMode !== ID_KernelMode) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_KernelMode mismatch");
    if (EX_RestartPC !== ID_RestartPC) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_RestartPC mismatch");
    if (EX_IsBDS !== ID_IsBDS) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_IsBDS mismatch");
    if (EX_Trap !== ID_Trap) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_Trap mismatch");
    if (EX_TrapCond !== ID_TrapCond) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_TrapCond mismatch");
    if (EX_EX_CanErr !== ID_EX_CanErr) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_EX_CanErr mismatch");
    if (EX_M_CanErr !== ID_M_CanErr) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_M_CanErr mismatch");
    if (EX_ReadData1 !== ID_ReadData1) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ReadData1 mismatch");
    if (EX_ReadData2 !== ID_ReadData2) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] EX_ReadData2 mismatch");
end
endtask

// Task to check ID_Stall/ID_Flush behavior
task check_id_stall_flush;
begin
    if (EX_ALUOp !== 5'b0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_ALUOp not cleared");
    if (EX_MemRead !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_MemRead not cleared");
    if (EX_MemWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_MemWrite not cleared");
    if (EX_RegWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_RegWrite not cleared");
    if (EX_Trap !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Trap not cleared");
    if (EX_EX_CanErr !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_EX_CanErr not cleared");
    if (EX_M_CanErr !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_M_CanErr not cleared");
    if (EX_WantRsByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_WantRsByEX not cleared");
    if (EX_NeedRsByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_NeedRsByEX not cleared");
    if (EX_WantRtByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_WantRtByEX not cleared");
    if (EX_NeedRtByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_NeedRtByEX not cleared");
    // Check other signals still pass through
    if (EX_Link !== ID_Link) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Link mismatch");
    if (EX_TrapCond !== ID_TrapCond) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_TrapCond mismatch");
    if (EX_Rs !== ID_Rs) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Rs mismatch");
    if (EX_Rt !== ID_Rt) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_Rt mismatch");
    if (EX_ReadData1 !== ID_ReadData1) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_ReadData1 mismatch");
    if (EX_ReadData2 !== ID_ReadData2) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_ReadData2 mismatch");
    if (EX_RestartPC !== ID_RestartPC) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_RestartPC mismatch");
end
endtask

// Task to check sign extension
task check_signext;
begin
    if (ID_SignExtImm[16]) begin
        expected_signext = {15'h7FFF, ID_SignExtImm};
    end else begin
        expected_signext = {15'h0000, ID_SignExtImm};
    end
    if (EX_SignExtImm !== expected_signext) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] Sign extension mismatch");
end
endtask

// Task to check link register destination
task check_linkregdst;
begin
    if (EX_Link && expected_ex_regdst) begin
        expected_linkregdst = 2'b10;
    end else if (!EX_Link && expected_ex_regdst) begin
        expected_linkregdst = 2'b01;
    end else begin
        expected_linkregdst = 2'b00;
    end
    if (EX_LinkRegDst !== expected_linkregdst) $fatal(1, "[REQ_LINK_REG_DST] LinkRegDst mismatch");
end
endtask

// Task to check field extraction
task check_fields;
begin
    expected_rd = EX_SignExtImm[15:11];
    expected_shamt = EX_SignExtImm[10:6];
    if (EX_Rd !== expected_rd) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Rd mismatch");
    if (EX_Shamt !== expected_shamt) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Shamt mismatch");
end
endtask

// Task to perform reset and verify
task test_reset;
    input test_id;
    input use_stall;
    input use_flush;
begin
    // Assert reset and keep it asserted
    reset = 1;
    init_inputs();
    
    // Set stall/flush conditions if requested
    if (use_stall) begin
        EX_Stall = 1;
        ID_Stall = 1;
    end
    if (use_flush) begin
        ID_Flush = 1;
    end
    
    // Set non-zero inputs while reset is asserted
    set_all_inputs();
    
    // Wait for clock edge while reset is still asserted
    @(negedge clock);
    
    // Check all outputs are zero
    check_all_zero();
    
    // Deassert reset
    reset = 0;
    @(negedge clock);
    
    test_count++;
    $display("Test %0d passed: [REQ_RESET] %s", test_id, 
             use_stall ? "reset_with_stall" : 
             use_flush ? "reset_with_flush" : "reset_active");
end
endtask

// Initial block for test sequence
initial begin
    // Test 1: Reset active
    test_reset(1, 0, 0);

    // Test 2: Reset with stall
    test_reset(2, 1, 0);

    // Test 3: Reset with flush
    test_reset(3, 0, 1);

    // Test 4: Normal operation
    reset = 0;
    init_inputs();
    set_all_inputs();
    ID_Stall = 0;
    ID_Flush = 0;
    EX_Stall = 0;
    @(negedge clock);
    check_normal_pass();
    check_signext();
    check_linkregdst();
    check_fields();
    test_count++;
    $display("Test 4 passed: [REQ_NORMAL_PASS_THROUGH] normal_operation");

    // Test 5: Normal with data
    reset = 0;
    init_inputs();
    ID_ReadData1 = 32'h11111111;
    ID_ReadData2 = 32'h22222222;
    ID_Rs = 5'b00001;
    ID_Rt = 5'b00010;
    ID_SignExtImm = 17'b0_0000_0000_0000_0001;
    @(negedge clock);
    if (EX_ReadData1 !== 32'h11111111) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] ReadData1 mismatch");
    if (EX_ReadData2 !== 32'h22222222) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] ReadData2 mismatch");
    if (EX_Rs !== 5'b00001) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] Rs mismatch");
    if (EX_Rt !== 5'b00010) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] Rt mismatch");
    check_signext();
    test_count++;
    $display("Test 5 passed: [REQ_NORMAL_PASS_THROUGH] normal_with_data");

    // Test 6: Normal with control
    reset = 0;
    init_inputs();
    ID_ALUOp = 5'b11111;
    ID_MemRead = 1;
    ID_MemWrite = 1;
    ID_RegWrite = 1;
    ID_Trap = 1;
    ID_TrapCond = 1;
    @(negedge clock);
    if (EX_ALUOp !== 5'b11111) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] ALUOp mismatch");
    if (EX_MemRead !== 1) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] MemRead mismatch");
    if (EX_MemWrite !== 1) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] MemWrite mismatch");
    if (EX_RegWrite !== 1) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] RegWrite mismatch");
    if (EX_Trap !== 1) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] Trap mismatch");
    if (EX_TrapCond !== 1) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] TrapCond mismatch");
    test_count++;
    $display("Test 6 passed: [REQ_NORMAL_PASS_THROUGH] normal_with_control");

    // Test 7: EX_Stall active
    reset = 0;
    init_inputs();
    set_all_inputs();
    @(negedge clock);
    // Capture current outputs
    saved_rd1 = EX_ReadData1;
    saved_rd2 = EX_ReadData2;
    saved_aluop = EX_ALUOp;
    saved_memread = EX_MemRead;
    saved_memwrite = EX_MemWrite;
    saved_regwrite = EX_RegWrite;
    
    // Change inputs and assert EX_Stall
    ID_ReadData1 = 32'hFFFFFFFF;
    ID_ReadData2 = 32'hAAAAAAAA;
    ID_ALUOp = 5'b00000;
    ID_MemRead = 0;
    ID_MemWrite = 0;
    ID_RegWrite = 0;
    EX_Stall = 1;
    @(negedge clock);
    if (EX_ReadData1 !== saved_rd1) $fatal(1, "[REQ_EX_STALL] ReadData1 changed during stall");
    if (EX_ReadData2 !== saved_rd2) $fatal(1, "[REQ_EX_STALL] ReadData2 changed during stall");
    if (EX_ALUOp !== saved_aluop) $fatal(1, "[REQ_EX_STALL] ALUOp changed during stall");
    if (EX_MemRead !== saved_memread) $fatal(1, "[REQ_EX_STALL] MemRead changed during stall");
    if (EX_MemWrite !== saved_memwrite) $fatal(1, "[REQ_EX_STALL] MemWrite changed during stall");
    if (EX_RegWrite !== saved_regwrite) $fatal(1, "[REQ_EX_STALL] RegWrite changed during stall");
    test_count++;
    $display("Test 7 passed: [REQ_EX_STALL] ex_stall_active");

    // Test 8: EX_Stall with ID_Stall
    reset = 0;
    init_inputs();
    set_all_inputs();
    @(negedge clock);
    saved_rd1 = EX_ReadData1;
    saved_rd2 = EX_ReadData2;
    saved_aluop = EX_ALUOp;
    EX_Stall = 1;
    ID_Stall = 1;
    ID_ReadData1 = 32'h12345678;
    ID_ReadData2 = 32'h87654321;
    ID_ALUOp = 5'b01010;
    @(negedge clock);
    if (EX_ReadData1 !== saved_rd1) $fatal(1, "[REQ_EX_STALL] ReadData1 changed during EX_Stall+ID_Stall");
    if (EX_ReadData2 !== saved_rd2) $fatal(1, "[REQ_EX_STALL] ReadData2 changed during EX_Stall+ID_Stall");
    if (EX_ALUOp !== saved_aluop) $fatal(1, "[REQ_EX_STALL] ALUOp changed during EX_Stall+ID_Stall");
    test_count++;
    $display("Test 8 passed: [REQ_EX_STALL] ex_stall_with_id_stall");

    // Test 9: EX_Stall with flush
    reset = 0;
    init_inputs();
    set_all_inputs();
    @(negedge clock);
    saved_rd1 = EX_ReadData1;
    saved_rd2 = EX_ReadData2;
    saved_aluop = EX_ALUOp;
    EX_Stall = 1;
    ID_Flush = 1;
    ID_ReadData1 = 32'hDEADBEEF;
    ID_ReadData2 = 32'hCAFEBABE;
    ID_ALUOp = 5'b11111;
    @(negedge clock);
    if (EX_ReadData1 !== saved_rd1) $fatal(1, "[REQ_EX_STALL] ReadData1 changed during EX_Stall+Flush");
    if (EX_ReadData2 !== saved_rd2) $fatal(1, "[REQ_EX_STALL] ReadData2 changed during EX_Stall+Flush");
    if (EX_ALUOp !== saved_aluop) $fatal(1, "[REQ_EX_STALL] ALUOp changed during EX_Stall+Flush");
    test_count++;
    $display("Test 9 passed: [REQ_EX_STALL] ex_stall_with_flush");

    // Test 10: Stall with changed operand
    reset = 0;
    init_inputs();
    set_all_inputs();
    @(negedge clock);
    saved_rd1 = EX_ReadData1;
    saved_rd2 = EX_ReadData2;
    EX_Stall = 1;
    ID_ReadData1 = 32'h11111111;
    ID_ReadData2 = 32'h22222222;
    @(negedge clock);
    if (EX_ReadData1 !== saved_rd1) $fatal(1, "[REQ_EX_STALL] ReadData1 changed during stall with changed operand");
    if (EX_ReadData2 !== saved_rd2) $fatal(1, "[REQ_EX_STALL] ReadData2 changed during stall with changed operand");
    test_count++;
    $display("Test 10 passed: [REQ_EX_STALL] stall_with_changed_operand");

    // Test 11: ID_Stall active
    reset = 0;
    init_inputs();
    set_all_inputs();
    ID_Stall = 1;
    @(negedge clock);
    check_id_stall_flush();
    test_count++;
    $display("Test 11 passed: [REQ_ID_STALL_OR_FLUSH] id_stall_active");

    // Test 12: ID_Flush active
    reset = 0;
    init_inputs();
    set_all_inputs();
    ID_Flush = 1;
    @(negedge clock);
    check_id_stall_flush();
    test_count++;
    $display("Test 12 passed: [REQ_ID_STALL_OR_FLUSH] id_flush_active");

    // Test 13: ID_Stall with ALUOp
    reset = 0;
    init_inputs();
    set_all_inputs();
    ID_ALUOp = 5'b10101;
    ID_Stall = 1;
    @(negedge clock);
    if (EX_ALUOp !== 5'b0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] ALUOp not cleared during ID_Stall");
    test_count++;
    $display("Test 13 passed: [REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop");

    // Test 14: ID_Flush with MemRead
    reset = 0;
    init_inputs();
    set_all_inputs();
    ID_MemRead = 1;
    ID_Flush = 1;
    @(negedge clock);
    if (EX_MemRead !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] MemRead not cleared during ID_Flush");
    test_count++;
    $display("Test 14 passed: [REQ_ID_STALL_OR_FLUSH] id_flush_with_memread");

    // Test 15: Stall with register write
    reset = 0;
    init_inputs();
    set_all_inputs();
    ID_RegWrite = 1;
    ID_Stall = 1;
    @(negedge clock);
    if (EX_RegWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] RegWrite not cleared during ID_Stall");
    test_count++;
    $display("Test 15 passed: [REQ_ID_STALL_OR_FLUSH] stall_with_register_write");

    // Test 16: Flush with memory write
    reset = 0;
    init_inputs();
    set_all_inputs();
    ID_MemWrite = 1;
    ID_Flush = 1;
    @(negedge clock);
    if (EX_MemWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] MemWrite not cleared during ID_Flush");
    test_count++;
    $display("Test 16 passed: [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write");

    // Test 17: Positive immediate
    reset = 0;
    init_inputs();
    ID_SignExtImm = 17'b0_0000_0000_0000_0001;
    @(negedge clock);
    if (EX_SignExtImm !== 32'h00000001) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] Positive immediate sign extension failed");
    test_count++;
    $display("Test 17 passed: [REQ_SIGN_EXTEND_IMMEDIATE] positive_immediate");

    // Test 18: Negative immediate
    reset = 0;
    init_inputs();
    ID_SignExtImm = 17'b1_0000_0000_0000_0001;
    @(negedge clock);
    if (EX_SignExtImm !== 32'hFFFF8001) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] Negative immediate sign extension failed");
    test_count++;
    $display("Test 18 passed: [REQ_SIGN_EXTEND_IMMEDIATE] negative_immediate");

    // Test 19: Zero immediate
    reset = 0;
    init_inputs();
    ID_SignExtImm = 17'b0;
    @(negedge clock);
    if (EX_SignExtImm !== 32'h00000000) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] Zero immediate sign extension failed");
    test_count++;
    $display("Test 19 passed: [REQ_SIGN_EXTEND_IMMEDIATE] zero_immediate");

    // Test 20: Link operation
    reset = 0;
    init_inputs();
    ID_Link = 1;
    ID_RegDst = 1;
    expected_ex_regdst = 1;
    @(negedge clock);
    if (EX_LinkRegDst !== 2'b10) $fatal(1, "[REQ_LINK_REG_DST] Link operation LinkRegDst mismatch");
    test_count++;
    $display("Test 20 passed: [REQ_LINK_REG_DST] link_operation");

    // Test 21: Rd destination
    reset = 0;
    init_inputs();
    ID_Link = 0;
    ID_RegDst = 1;
    expected_ex_regdst = 1;
    @(negedge clock);
    if (EX_LinkRegDst !== 2'b01) $fatal(1, "[REQ_LINK_REG_DST] Rd destination LinkRegDst mismatch");
    test_count++;
    $display("Test 21 passed: [REQ_LINK_REG_DST] rd_destination");

    // Test 22: Rt destination
    reset = 0;
    init_inputs();
    ID_Link = 0;
    ID_RegDst = 0;
    expected_ex_regdst = 0;
    @(negedge clock);
    if (EX_LinkRegDst !== 2'b00) $fatal(1, "[REQ_LINK_REG_DST] Rt destination LinkRegDst mismatch");
    test_count++;
    $display("Test 22 passed: [REQ_LINK_REG_DST] rt_destination");

    // Test 23: Rd field nonzero
    reset = 0;
    init_inputs();
    ID_SignExtImm = 17'b0_0000_0000_0000_0000;
    ID_SignExtImm[15:11] = 5'b10101;
    @(negedge clock);
    if (EX_Rd !== 5'b10101) $fatal(1, "[REQ_EXTRACT_FIELDS] Rd field extraction failed");
    test_count++;
    $display("Test 23 passed: [REQ_EXTRACT_FIELDS] rd_field_nonzero");

    // Test 24: Shamt field nonzero
    reset = 0;
    init_inputs();
    ID_SignExtImm = 17'b0;
    ID_SignExtImm[10:6] = 5'b01010;
    @(negedge clock);
    if (EX_Shamt !== 5'b01010) $fatal(1, "[REQ_EXTRACT_FIELDS] Shamt field extraction failed");
    test_count++;
    $display("Test 24 passed: [REQ_EXTRACT_FIELDS] shamt_field_nonzero");

    // Test 25: Both fields zero
    reset = 0;
    init_inputs();
    ID_SignExtImm = 17'b0;
    @(negedge clock);
    if (EX_Rd !== 5'b0) $fatal(1, "[REQ_EXTRACT_FIELDS] Rd field not zero");
    if (EX_Shamt !== 5'b0) $fatal(1, "[REQ_EXTRACT_FIELDS] Shamt field not zero");
    test_count++;
    $display("Test 25 passed: [REQ_EXTRACT_FIELDS] both_fields_zero");

    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
