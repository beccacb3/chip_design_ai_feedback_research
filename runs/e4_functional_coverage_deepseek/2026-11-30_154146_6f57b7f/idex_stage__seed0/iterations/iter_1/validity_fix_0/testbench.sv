module tb_IDEX_Stage;

  // Clock and reset
  logic clock;
  logic reset;
  
  // Control signals
  logic ID_Flush, ID_Stall, EX_Stall;
  
  // ID stage inputs
  logic ID_Link, ID_RegDst, ID_ALUSrcImm;
  logic [4:0] ID_ALUOp;
  logic ID_Movn, ID_Movz, ID_LLSC;
  logic ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf, ID_MemSignExtend;
  logic ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
  logic [4:0] ID_Rs, ID_Rt;
  logic ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX;
  logic ID_KernelMode;
  logic [31:0] ID_RestartPC;
  logic ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
  logic [31:0] ID_ReadData1, ID_ReadData2;
  logic [16:0] ID_SignExtImm;
  
  // EX stage outputs
  logic EX_Link;
  logic [1:0] EX_LinkRegDst;
  logic EX_ALUSrcImm;
  logic [4:0] EX_ALUOp;
  logic EX_Movn, EX_Movz, EX_LLSC;
  logic EX_MemRead, EX_MemWrite, EX_MemByte, EX_MemHalf, EX_MemSignExtend;
  logic EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
  logic [4:0] EX_Rs, EX_Rt;
  logic EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX;
  logic EX_KernelMode;
  logic [31:0] EX_RestartPC;
  logic EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
  logic [31:0] EX_ReadData1, EX_ReadData2;
  logic [31:0] EX_SignExtImm;
  logic [4:0] EX_Rd, EX_Shamt;
  
  // Testbench-local expected state tracking
  logic expected_EX_RegDst;
  logic expected_EX_Link;
  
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
  initial begin
    clock = 0;
    forever #5 clock = ~clock;
  end
  
  // Task to apply reset
  task apply_reset();
    reset = 1;
    ID_Flush = 0;
    ID_Stall = 0;
    EX_Stall = 0;
    // Set all inputs to known values
    ID_Link = 0; ID_RegDst = 0; ID_ALUSrcImm = 0;
    ID_ALUOp = 5'b0; ID_Movn = 0; ID_Movz = 0; ID_LLSC = 0;
    ID_MemRead = 0; ID_MemWrite = 0; ID_MemByte = 0; ID_MemHalf = 0;
    ID_MemSignExtend = 0; ID_Left = 0; ID_Right = 0; ID_RegWrite = 0;
    ID_MemtoReg = 0; ID_ReverseEndian = 0;
    ID_Rs = 5'b0; ID_Rt = 5'b0;
    ID_WantRsByEX = 0; ID_NeedRsByEX = 0; ID_WantRtByEX = 0; ID_NeedRtByEX = 0;
    ID_KernelMode = 0; ID_RestartPC = 32'b0; ID_IsBDS = 0;
    ID_Trap = 0; ID_TrapCond = 0; ID_EX_CanErr = 0; ID_M_CanErr = 0;
    ID_ReadData1 = 32'b0; ID_ReadData2 = 32'b0; ID_SignExtImm = 17'b0;
    expected_EX_RegDst = 0;
    expected_EX_Link = 0;
    @(negedge clock);
    @(negedge clock);
    reset = 0;
  endtask
  
  // Task to set all inputs to a known state
  task set_inputs(
    input logic link, regdst, alusrcimm,
    input logic [4:0] aluop,
    input logic movn, movz, llsc,
    input logic memread, memwrite, membyte, memhalf, memsignextend,
    input logic left, right, regwrite, memtoreg, reverseendian,
    input logic [4:0] rs, rt,
    input logic wantrs, needrs, wantrt, needrt,
    input logic kernelmode,
    input logic [31:0] restartpc,
    input logic isbds, trap, trapcond, excanerr, mcanerr,
    input logic [31:0] readdata1, readdata2,
    input logic [16:0] signextimm
  );
    ID_Link = link; ID_RegDst = regdst; ID_ALUSrcImm = alusrcimm;
    ID_ALUOp = aluop; ID_Movn = movn; ID_Movz = movz; ID_LLSC = llsc;
    ID_MemRead = memread; ID_MemWrite = memwrite; ID_MemByte = membyte;
    ID_MemHalf = memhalf; ID_MemSignExtend = memsignextend;
    ID_Left = left; ID_Right = right; ID_RegWrite = regwrite;
    ID_MemtoReg = memtoreg; ID_ReverseEndian = reverseendian;
    ID_Rs = rs; ID_Rt = rt;
    ID_WantRsByEX = wantrs; ID_NeedRsByEX = needrs;
    ID_WantRtByEX = wantrt; ID_NeedRtByEX = needrt;
    ID_KernelMode = kernelmode; ID_RestartPC = restartpc;
    ID_IsBDS = isbds; ID_Trap = trap; ID_TrapCond = trapcond;
    ID_EX_CanErr = excanerr; ID_M_CanErr = mcanerr;
    ID_ReadData1 = readdata1; ID_ReadData2 = readdata2;
    ID_SignExtImm = signextimm;
  endtask
  
  // Task to update expected state after a clock edge
  task update_expected_state();
    if (reset) begin
      expected_EX_RegDst = 0;
      expected_EX_Link = 0;
    end else if (EX_Stall) begin
      // Stall preserves state
    end else if (ID_Stall || ID_Flush) begin
      // Clear control signals, but pass through others
      expected_EX_RegDst = 0;
      expected_EX_Link = ID_Link;
    end else begin
      // Normal pass-through
      expected_EX_RegDst = ID_RegDst;
      expected_EX_Link = ID_Link;
    end
  endtask
  
  // Task to check all outputs are zero (for reset)
  task check_reset_outputs();
    if (EX_Link !== 0) $fatal(1, "[REQ_RESET] EX_Link not zero after reset");
    if (EX_LinkRegDst !== 2'b00) $fatal(1, "[REQ_RESET] EX_LinkRegDst not zero after reset");
    if (EX_ALUSrcImm !== 0) $fatal(1, "[REQ_RESET] EX_ALUSrcImm not zero after reset");
    if (EX_ALUOp !== 5'b0) $fatal(1, "[REQ_RESET] EX_ALUOp not zero after reset");
    if (EX_Movn !== 0) $fatal(1, "[REQ_RESET] EX_Movn not zero after reset");
    if (EX_Movz !== 0) $fatal(1, "[REQ_RESET] EX_Movz not zero after reset");
    if (EX_LLSC !== 0) $fatal(1, "[REQ_RESET] EX_LLSC not zero after reset");
    if (EX_MemRead !== 0) $fatal(1, "[REQ_RESET] EX_MemRead not zero after reset");
    if (EX_MemWrite !== 0) $fatal(1, "[REQ_RESET] EX_MemWrite not zero after reset");
    if (EX_MemByte !== 0) $fatal(1, "[REQ_RESET] EX_MemByte not zero after reset");
    if (EX_MemHalf !== 0) $fatal(1, "[REQ_RESET] EX_MemHalf not zero after reset");
    if (EX_MemSignExtend !== 0) $fatal(1, "[REQ_RESET] EX_MemSignExtend not zero after reset");
    if (EX_Left !== 0) $fatal(1, "[REQ_RESET] EX_Left not zero after reset");
    if (EX_Right !== 0) $fatal(1, "[REQ_RESET] EX_Right not zero after reset");
    if (EX_RegWrite !== 0) $fatal(1, "[REQ_RESET] EX_RegWrite not zero after reset");
    if (EX_MemtoReg !== 0) $fatal(1, "[REQ_RESET] EX_MemtoReg not zero after reset");
    if (EX_ReverseEndian !== 0) $fatal(1, "[REQ_RESET] EX_ReverseEndian not zero after reset");
    if (EX_Rs !== 5'b0) $fatal(1, "[REQ_RESET] EX_Rs not zero after reset");
    if (EX_Rt !== 5'b0) $fatal(1, "[REQ_RESET] EX_Rt not zero after reset");
    if (EX_WantRsByEX !== 0) $fatal(1, "[REQ_RESET] EX_WantRsByEX not zero after reset");
    if (EX_NeedRsByEX !== 0) $fatal(1, "[REQ_RESET] EX_NeedRsByEX not zero after reset");
    if (EX_WantRtByEX !== 0) $fatal(1, "[REQ_RESET] EX_WantRtByEX not zero after reset");
    if (EX_NeedRtByEX !== 0) $fatal(1, "[REQ_RESET] EX_NeedRtByEX not zero after reset");
    if (EX_KernelMode !== 0) $fatal(1, "[REQ_RESET] EX_KernelMode not zero after reset");
    if (EX_RestartPC !== 32'b0) $fatal(1, "[REQ_RESET] EX_RestartPC not zero after reset");
    if (EX_IsBDS !== 0) $fatal(1, "[REQ_RESET] EX_IsBDS not zero after reset");
    if (EX_Trap !== 0) $fatal(1, "[REQ_RESET] EX_Trap not zero after reset");
    if (EX_TrapCond !== 0) $fatal(1, "[REQ_RESET] EX_TrapCond not zero after reset");
    if (EX_EX_CanErr !== 0) $fatal(1, "[REQ_RESET] EX_EX_CanErr not zero after reset");
    if (EX_M_CanErr !== 0) $fatal(1, "[REQ_RESET] EX_M_CanErr not zero after reset");
    if (EX_ReadData1 !== 32'b0) $fatal(1, "[REQ_RESET] EX_ReadData1 not zero after reset");
    if (EX_ReadData2 !== 32'b0) $fatal(1, "[REQ_RESET] EX_ReadData2 not zero after reset");
    if (EX_SignExtImm !== 32'b0) $fatal(1, "[REQ_RESET] EX_SignExtImm not zero after reset");
    if (EX_Rd !== 5'b0) $fatal(1, "[REQ_RESET] EX_Rd not zero after reset");
    if (EX_Shamt !== 5'b0) $fatal(1, "[REQ_RESET] EX_Shamt not zero after reset");
  endtask
  
  // Task to check normal pass-through
  task check_normal_pass();
    // Check all control signals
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
  endtask
  
  // Task to check sign extension
  task check_sign_extend(input logic [16:0] imm);
    logic [31:0] expected;
    if (imm[16])
      expected = {15'h7FFF, imm};
    else
      expected = {15'h0000, imm};
    if (EX_SignExtImm !== expected) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] Sign extension mismatch");
  endtask
  
  // Task to check LinkRegDst
  task check_link_regdst();
    logic [1:0] expected;
    if (expected_EX_Link)
      expected = 2'b10;
    else if (expected_EX_RegDst)
      expected = 2'b01;
    else
      expected = 2'b00;
    if (EX_LinkRegDst !== expected) $fatal(1, "[REQ_LINK_REG_DST] EX_LinkRegDst mismatch");
  endtask
  
  // Task to check extracted fields
  task check_extracted_fields();
    if (EX_Rd !== EX_SignExtImm[15:11]) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Rd mismatch");
    if (EX_Shamt !== EX_SignExtImm[10:6]) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Shamt mismatch");
  endtask
  
  // Test sequence
  initial begin
    // Initialize all inputs
    apply_reset();
    
    // ========== [REQ_RESET] Tests ==========
    // Test reset_active
    reset = 1;
    ID_Flush = 0; ID_Stall = 0; EX_Stall = 0;
    set_inputs(1, 1, 1, 5'b10101, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
               5'b01010, 5'b10100, 1, 1, 1, 1, 1, 32'hDEADBEEF, 1, 1, 1, 1, 1,
               32'h12345678, 32'h9ABCDEF0, 17'b10101010101010101);
    @(negedge clock);
    @(posedge clock);
    #1;
    check_reset_outputs();
    update_expected_state();
    reset = 0;
    
    // Test reset_with_stall
    @(negedge clock);
    reset = 1;
    EX_Stall = 1;
    set_inputs(1, 1, 1, 5'b11111, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
               5'b11111, 5'b11111, 1, 1, 1, 1, 1, 32'hFFFFFFFF, 1, 1, 1, 1, 1,
               32'hFFFFFFFF, 32'hFFFFFFFF, 17'b11111111111111111);
    @(negedge clock);
    @(posedge clock);
    #1;
    check_reset_outputs();
    update_expected_state();
    reset = 0;
    EX_Stall = 0;
    
    // Test reset_with_flush
    @(negedge clock);
    reset = 1;
    ID_Flush = 1;
    set_inputs(1, 1, 1, 5'b11111, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
               5'b11111, 5'b11111, 1, 1, 1, 1, 1, 32'hFFFFFFFF, 1, 1, 1, 1, 1,
               32'hFFFFFFFF, 32'hFFFFFFFF, 17'b11111111111111111);
    @(negedge clock);
    @(posedge clock);
    #1;
    check_reset_outputs();
    update_expected_state();
    reset = 0;
    ID_Flush = 0;
    
    // ========== [REQ_NORMAL_PASS_THROUGH] Tests ==========
    // Test normal_operation
    @(negedge clock);
    ID_Flush = 0; ID_Stall = 0; EX_Stall = 0;
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    check_normal_pass();
    check_sign_extend(17'b0);
    check_link_regdst();
    check_extracted_fields();
    
    // Test normal_with_data
    @(negedge clock);
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'hAAAAAAAA, 32'h55555555, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    if (EX_ReadData1 !== 32'hAAAAAAAA) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] ReadData1 mismatch");
    if (EX_ReadData2 !== 32'h55555555) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] ReadData2 mismatch");
    
    // Test normal_with_control
    @(negedge clock);
    set_inputs(1, 1, 1, 5'b01010, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
               5'b00001, 5'b00010, 1, 1, 1, 1, 1, 32'h12345678, 1, 1, 1, 1, 1,
               32'h11111111, 32'h22222222, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    check_normal_pass();
    check_link_regdst();
    check_extracted_fields();
    
    // ========== [REQ_EX_STALL] Tests ==========
    // Test ex_stall_active
    @(negedge clock);
    // First load some data
    ID_Flush = 0; ID_Stall = 0; EX_Stall = 0;
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    
    // Now stall
    @(negedge clock);
    EX_Stall = 1;
    set_inputs(1, 1, 1, 5'b11111, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
               5'b11111, 5'b11111, 1, 1, 1, 1, 1, 32'hFFFFFFFF, 1, 1, 1, 1, 1,
               32'hFFFFFFFF, 32'hFFFFFFFF, 17'b11111111111111111);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    // Outputs should still be from previous cycle
    if (EX_Link !== 0) $fatal(1, "[REQ_EX_STALL] EX_Link changed during stall");
    if (EX_ALUOp !== 5'b0) $fatal(1, "[REQ_EX_STALL] EX_ALUOp changed during stall");
    if (EX_ReadData1 !== 32'h0) $fatal(1, "[REQ_EX_STALL] EX_ReadData1 changed during stall");
    EX_Stall = 0;
    
    // Test ex_stall_with_id_stall
    @(negedge clock);
    EX_Stall = 1;
    ID_Stall = 1;
    set_inputs(1, 1, 1, 5'b11111, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
               5'b11111, 5'b11111, 1, 1, 1, 1, 1, 32'hFFFFFFFF, 1, 1, 1, 1, 1,
               32'hFFFFFFFF, 32'hFFFFFFFF, 17'b11111111111111111);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    if (EX_Link !== 0) $fatal(1, "[REQ_EX_STALL] EX_Link changed during stall with ID_Stall");
    if (EX_ALUOp !== 5'b0) $fatal(1, "[REQ_EX_STALL] EX_ALUOp changed during stall with ID_Stall");
    EX_Stall = 0;
    ID_Stall = 0;
    
    // Test ex_stall_with_flush
    @(negedge clock);
    EX_Stall = 1;
    ID_Flush = 1;
    set_inputs(1, 1, 1, 5'b11111, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
               5'b11111, 5'b11111, 1, 1, 1, 1, 1, 32'hFFFFFFFF, 1, 1, 1, 1, 1,
               32'hFFFFFFFF, 32'hFFFFFFFF, 17'b11111111111111111);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    if (EX_Link !== 0) $fatal(1, "[REQ_EX_STALL] EX_Link changed during stall with ID_Flush");
    if (EX_ALUOp !== 5'b0) $fatal(1, "[REQ_EX_STALL] EX_ALUOp changed during stall with ID_Flush");
    EX_Stall = 0;
    ID_Flush = 0;
    
    // Test stall_with_changed_operand
    @(negedge clock);
    // Load initial data
    EX_Stall = 0;
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h11111111, 32'h22222222, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    // Now stall and change operands
    @(negedge clock);
    EX_Stall = 1;
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'hAAAAAAAA, 32'hBBBBBBBB, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    if (EX_ReadData1 !== 32'h11111111) $fatal(1, "[REQ_EX_STALL] ReadData1 changed during stall");
    if (EX_ReadData2 !== 32'h22222222) $fatal(1, "[REQ_EX_STALL] ReadData2 changed during stall");
    EX_Stall = 0;
    
    // ========== [REQ_ID_STALL_OR_FLUSH] Tests ==========
    // Test id_stall_active
    @(negedge clock);
    ID_Stall = 1;
    set_inputs(1, 1, 1, 5'b10101, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
               5'b00001, 5'b00010, 1, 1, 1, 1, 1, 32'h12345678, 1, 1, 1, 1, 1,
               32'h11111111, 32'h22222222, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    // ALUOp, memory, regwrite, trap, error, register-usage should be zero
    if (EX_ALUOp !== 5'b0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] ALUOp not cleared during ID_Stall");
    if (EX_MemRead !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] MemRead not cleared during ID_Stall");
    if (EX_MemWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] MemWrite not cleared during ID_Stall");
    if (EX_RegWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] RegWrite not cleared during ID_Stall");
    if (EX_Trap !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] Trap not cleared during ID_Stall");
    if (EX_EX_CanErr !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_CanErr not cleared during ID_Stall");
    if (EX_M_CanErr !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] M_CanErr not cleared during ID_Stall");
    if (EX_WantRsByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] WantRsByEX not cleared during ID_Stall");
    if (EX_NeedRsByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] NeedRsByEX not cleared during ID_Stall");
    if (EX_WantRtByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] WantRtByEX not cleared during ID_Stall");
    if (EX_NeedRtByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] NeedRtByEX not cleared during ID_Stall");
    // Other signals should pass through
    if (EX_Link !== 1) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] Link not passed through during ID_Stall");
    if (EX_Rs !== 5'b00001) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] Rs not passed through during ID_Stall");
    if (EX_Rt !== 5'b00010) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] Rt not passed through during ID_Stall");
    if (EX_ReadData1 !== 32'h11111111) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] ReadData1 not passed through during ID_Stall");
    ID_Stall = 0;
    
    // Test id_flush_active
    @(negedge clock);
    ID_Flush = 1;
    set_inputs(1, 1, 1, 5'b10101, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
               5'b00001, 5'b00010, 1, 1, 1, 1, 1, 32'h12345678, 1, 1, 1, 1, 1,
               32'h11111111, 32'h22222222, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    if (EX_ALUOp !== 5'b0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] ALUOp not cleared during ID_Flush");
    if (EX_MemRead !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] MemRead not cleared during ID_Flush");
    if (EX_MemWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] MemWrite not cleared during ID_Flush");
    if (EX_RegWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] RegWrite not cleared during ID_Flush");
    if (EX_Trap !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] Trap not cleared during ID_Flush");
    if (EX_EX_CanErr !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] EX_CanErr not cleared during ID_Flush");
    if (EX_M_CanErr !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] M_CanErr not cleared during ID_Flush");
    if (EX_WantRsByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] WantRsByEX not cleared during ID_Flush");
    if (EX_NeedRsByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] NeedRsByEX not cleared during ID_Flush");
    if (EX_WantRtByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] WantRtByEX not cleared during ID_Flush");
    if (EX_NeedRtByEX !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] NeedRtByEX not cleared during ID_Flush");
    if (EX_Link !== 1) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] Link not passed through during ID_Flush");
    if (EX_Rs !== 5'b00001) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] Rs not passed through during ID_Flush");
    if (EX_Rt !== 5'b00010) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] Rt not passed through during ID_Flush");
    ID_Flush = 0;
    
    // Test id_stall_with_aluop
    @(negedge clock);
    ID_Stall = 1;
    set_inputs(0, 0, 0, 5'b11111, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    if (EX_ALUOp !== 5'b0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] ALUOp not cleared during ID_Stall with ALUOp set");
    ID_Stall = 0;
    
    // Test id_flush_with_memread
    @(negedge clock);
    ID_Flush = 1;
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    if (EX_MemRead !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] MemRead not cleared during ID_Flush with MemRead set");
    ID_Flush = 0;
    
    // Test stall_with_register_write
    @(negedge clock);
    ID_Stall = 1;
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    if (EX_RegWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] RegWrite not cleared during ID_Stall with RegWrite set");
    ID_Stall = 0;
    
    // Test flush_with_memory_write
    @(negedge clock);
    ID_Flush = 1;
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    if (EX_MemWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] MemWrite not cleared during ID_Flush with MemWrite set");
    ID_Flush = 0;
    
    // ========== [REQ_SIGN_EXTEND_IMMEDIATE] Tests ==========
    // Test positive_immediate
    @(negedge clock);
    ID_Flush = 0; ID_Stall = 0; EX_Stall = 0;
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000001);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    check_sign_extend(17'b00000000000000001);
    
    // Test negative_immediate
    @(negedge clock);
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b10000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    check_sign_extend(17'b10000000000000000);
    
    // Test zero_immediate
    @(negedge clock);
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    check_sign_extend(17'b0);
    
    // ========== [REQ_LINK_REG_DST] Tests ==========
    // Test link_operation
    @(negedge clock);
    set_inputs(1, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    check_link_regdst();
    if (EX_LinkRegDst !== 2'b10) $fatal(1, "[REQ_LINK_REG_DST] LinkRegDst not 2'b10 for link operation");
    
    // Test rd_destination
    @(negedge clock);
    set_inputs(0, 1, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    check_link_regdst();
    if (EX_LinkRegDst !== 2'b01) $fatal(1, "[REQ_LINK_REG_DST] LinkRegDst not 2'b01 for rd destination");
    
    // Test rt_destination
    @(negedge clock);
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    check_link_regdst();
    if (EX_LinkRegDst !== 2'b00) $fatal(1, "[REQ_LINK_REG_DST] LinkRegDst not 2'b00 for rt destination");
    
    // ========== [REQ_EXTRACT_FIELDS] Tests ==========
    // Test rd_field_nonzero
    @(negedge clock);
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000000);
    // Set immediate with rd field = 5'b10101 (bits 15:11)
    ID_SignExtImm = 17'b00010101000000000;
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    check_extracted_fields();
    if (EX_Rd !== 5'b10101) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Rd not extracted correctly");
    
    // Test shamt_field_nonzero
    @(negedge clock);
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000000);
    // Set immediate with shamt field = 5'b01010 (bits 10:6)
    ID_SignExtImm = 17'b00000000010101000;
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    check_extracted_fields();
    if (EX_Shamt !== 5'b01010) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Shamt not extracted correctly");
    
    // Test both_fields_zero
    @(negedge clock);
    set_inputs(0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
               5'b00000, 5'b00000, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
               32'h00000000, 32'h00000000, 17'b00000000000000000);
    @(negedge clock);
    @(posedge clock);
    #1;
    update_expected_state();
    check_extracted_fields();
    if (EX_Rd !== 5'b0) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Rd not zero when fields are zero");
    if (EX_Shamt !== 5'b0) $fatal(1, "[REQ_EXTRACT_FIELDS] EX_Shamt not zero when fields are zero");
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
