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
  
  // EX stage outputs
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
      @(negedge clock);
    end
  endtask
  
  // Task to set all ID inputs to known values
  task set_id_inputs();
    begin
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
  task check_all_zero(input string tag);
    begin
      if (EX_Link !== 0) $fatal(1, "FAIL [%s]: EX_Link not zero", tag);
      if (EX_LinkRegDst !== 2'b00) $fatal(1, "FAIL [%s]: EX_LinkRegDst not zero", tag);
      if (EX_ALUSrcImm !== 0) $fatal(1, "FAIL [%s]: EX_ALUSrcImm not zero", tag);
      if (EX_ALUOp !== 5'b0) $fatal(1, "FAIL [%s]: EX_ALUOp not zero", tag);
      if (EX_Movn !== 0) $fatal(1, "FAIL [%s]: EX_Movn not zero", tag);
      if (EX_Movz !== 0) $fatal(1, "FAIL [%s]: EX_Movz not zero", tag);
      if (EX_LLSC !== 0) $fatal(1, "FAIL [%s]: EX_LLSC not zero", tag);
      if (EX_MemRead !== 0) $fatal(1, "FAIL [%s]: EX_MemRead not zero", tag);
      if (EX_MemWrite !== 0) $fatal(1, "FAIL [%s]: EX_MemWrite not zero", tag);
      if (EX_MemByte !== 0) $fatal(1, "FAIL [%s]: EX_MemByte not zero", tag);
      if (EX_MemHalf !== 0) $fatal(1, "FAIL [%s]: EX_MemHalf not zero", tag);
      if (EX_MemSignExtend !== 0) $fatal(1, "FAIL [%s]: EX_MemSignExtend not zero", tag);
      if (EX_Left !== 0) $fatal(1, "FAIL [%s]: EX_Left not zero", tag);
      if (EX_Right !== 0) $fatal(1, "FAIL [%s]: EX_Right not zero", tag);
      if (EX_RegWrite !== 0) $fatal(1, "FAIL [%s]: EX_RegWrite not zero", tag);
      if (EX_MemtoReg !== 0) $fatal(1, "FAIL [%s]: EX_MemtoReg not zero", tag);
      if (EX_ReverseEndian !== 0) $fatal(1, "FAIL [%s]: EX_ReverseEndian not zero", tag);
      if (EX_Rs !== 5'b0) $fatal(1, "FAIL [%s]: EX_Rs not zero", tag);
      if (EX_Rt !== 5'b0) $fatal(1, "FAIL [%s]: EX_Rt not zero", tag);
      if (EX_WantRsByEX !== 0) $fatal(1, "FAIL [%s]: EX_WantRsByEX not zero", tag);
      if (EX_NeedRsByEX !== 0) $fatal(1, "FAIL [%s]: EX_NeedRsByEX not zero", tag);
      if (EX_WantRtByEX !== 0) $fatal(1, "FAIL [%s]: EX_WantRtByEX not zero", tag);
      if (EX_NeedRtByEX !== 0) $fatal(1, "FAIL [%s]: EX_NeedRtByEX not zero", tag);
      if (EX_KernelMode !== 0) $fatal(1, "FAIL [%s]: EX_KernelMode not zero", tag);
      if (EX_RestartPC !== 32'b0) $fatal(1, "FAIL [%s]: EX_RestartPC not zero", tag);
      if (EX_IsBDS !== 0) $fatal(1, "FAIL [%s]: EX_IsBDS not zero", tag);
      if (EX_Trap !== 0) $fatal(1, "FAIL [%s]: EX_Trap not zero", tag);
      if (EX_TrapCond !== 0) $fatal(1, "FAIL [%s]: EX_TrapCond not zero", tag);
      if (EX_EX_CanErr !== 0) $fatal(1, "FAIL [%s]: EX_EX_CanErr not zero", tag);
      if (EX_M_CanErr !== 0) $fatal(1, "FAIL [%s]: EX_M_CanErr not zero", tag);
      if (EX_ReadData1 !== 32'b0) $fatal(1, "FAIL [%s]: EX_ReadData1 not zero", tag);
      if (EX_ReadData2 !== 32'b0) $fatal(1, "FAIL [%s]: EX_ReadData2 not zero", tag);
      if (EX_SignExtImm !== 32'b0) $fatal(1, "FAIL [%s]: EX_SignExtImm not zero", tag);
      if (EX_Rd !== 5'b0) $fatal(1, "FAIL [%s]: EX_Rd not zero", tag);
      if (EX_Shamt !== 5'b0) $fatal(1, "FAIL [%s]: EX_Shamt not zero", tag);
    end
  endtask
  
  // Task to set all ID inputs to non-zero values
  task set_id_inputs_nonzero();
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
      ID_Rs = 5'b01010;
      ID_Rt = 5'b10100;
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
      ID_SignExtImm = 17'b1_0000_0000_0000_0001;
    end
  endtask
  
  // Task to check all outputs match non-zero inputs
  task check_all_nonzero(input string tag);
    begin
      if (EX_Link !== 1) $fatal(1, "FAIL [%s]: EX_Link mismatch", tag);
      if (EX_LinkRegDst !== 2'b10) $fatal(1, "FAIL [%s]: EX_LinkRegDst mismatch", tag);
      if (EX_ALUSrcImm !== 1) $fatal(1, "FAIL [%s]: EX_ALUSrcImm mismatch", tag);
      if (EX_ALUOp !== 5'b10101) $fatal(1, "FAIL [%s]: EX_ALUOp mismatch", tag);
      if (EX_Movn !== 1) $fatal(1, "FAIL [%s]: EX_Movn mismatch", tag);
      if (EX_Movz !== 1) $fatal(1, "FAIL [%s]: EX_Movz mismatch", tag);
      if (EX_LLSC !== 1) $fatal(1, "FAIL [%s]: EX_LLSC mismatch", tag);
      if (EX_MemRead !== 1) $fatal(1, "FAIL [%s]: EX_MemRead mismatch", tag);
      if (EX_MemWrite !== 1) $fatal(1, "FAIL [%s]: EX_MemWrite mismatch", tag);
      if (EX_MemByte !== 1) $fatal(1, "FAIL [%s]: EX_MemByte mismatch", tag);
      if (EX_MemHalf !== 1) $fatal(1, "FAIL [%s]: EX_MemHalf mismatch", tag);
      if (EX_MemSignExtend !== 1) $fatal(1, "FAIL [%s]: EX_MemSignExtend mismatch", tag);
      if (EX_Left !== 1) $fatal(1, "FAIL [%s]: EX_Left mismatch", tag);
      if (EX_Right !== 1) $fatal(1, "FAIL [%s]: EX_Right mismatch", tag);
      if (EX_RegWrite !== 1) $fatal(1, "FAIL [%s]: EX_RegWrite mismatch", tag);
      if (EX_MemtoReg !== 1) $fatal(1, "FAIL [%s]: EX_MemtoReg mismatch", tag);
      if (EX_ReverseEndian !== 1) $fatal(1, "FAIL [%s]: EX_ReverseEndian mismatch", tag);
      if (EX_Rs !== 5'b01010) $fatal(1, "FAIL [%s]: EX_Rs mismatch", tag);
      if (EX_Rt !== 5'b10100) $fatal(1, "FAIL [%s]: EX_Rt mismatch", tag);
      if (EX_WantRsByEX !== 1) $fatal(1, "FAIL [%s]: EX_WantRsByEX mismatch", tag);
      if (EX_NeedRsByEX !== 1) $fatal(1, "FAIL [%s]: EX_NeedRsByEX mismatch", tag);
      if (EX_WantRtByEX !== 1) $fatal(1, "FAIL [%s]: EX_WantRtByEX mismatch", tag);
      if (EX_NeedRtByEX !== 1) $fatal(1, "FAIL [%s]: EX_NeedRtByEX mismatch", tag);
      if (EX_KernelMode !== 1) $fatal(1, "FAIL [%s]: EX_KernelMode mismatch", tag);
      if (EX_RestartPC !== 32'hDEADBEEF) $fatal(1, "FAIL [%s]: EX_RestartPC mismatch", tag);
      if (EX_IsBDS !== 1) $fatal(1, "FAIL [%s]: EX_IsBDS mismatch", tag);
      if (EX_Trap !== 1) $fatal(1, "FAIL [%s]: EX_Trap mismatch", tag);
      if (EX_TrapCond !== 1) $fatal(1, "FAIL [%s]: EX_TrapCond mismatch", tag);
      if (EX_EX_CanErr !== 1) $fatal(1, "FAIL [%s]: EX_EX_CanErr mismatch", tag);
      if (EX_M_CanErr !== 1) $fatal(1, "FAIL [%s]: EX_M_CanErr mismatch", tag);
      if (EX_ReadData1 !== 32'h12345678) $fatal(1, "FAIL [%s]: EX_ReadData1 mismatch", tag);
      if (EX_ReadData2 !== 32'h9ABCDEF0) $fatal(1, "FAIL [%s]: EX_ReadData2 mismatch", tag);
      if (EX_SignExtImm !== 32'hFFFF8001) $fatal(1, "FAIL [%s]: EX_SignExtImm mismatch", tag);
      if (EX_Rd !== 5'b00000) $fatal(1, "FAIL [%s]: EX_Rd mismatch", tag);
      if (EX_Shamt !== 5'b00000) $fatal(1, "FAIL [%s]: EX_Shamt mismatch", tag);
    end
  endtask
  
  // Test: Reset
  initial begin
    // Initialize all inputs
    set_id_inputs();
    apply_reset();
    check_all_zero("REQ_RESET reset_active");
    
    // Reset with stall
    set_id_inputs_nonzero();
    EX_Stall = 1;
    ID_Stall = 1;
    ID_Flush = 1;
    reset = 1;
    @(negedge clock);
    @(negedge clock);
    check_all_zero("REQ_RESET reset_with_stall");
    reset = 0;
    EX_Stall = 0;
    ID_Stall = 0;
    ID_Flush = 0;
    @(negedge clock);
    
    // Reset with flush
    set_id_inputs_nonzero();
    ID_Flush = 1;
    reset = 1;
    @(negedge clock);
    @(negedge clock);
    check_all_zero("REQ_RESET reset_with_flush");
    reset = 0;
    ID_Flush = 0;
    @(negedge clock);
    
    $display("REQ_RESET tests passed");
  end
  
  // Test: EX_Stall
  initial begin
    // Setup: load some values first
    @(negedge clock);
    set_id_inputs_nonzero();
    ID_Flush = 0;
    ID_Stall = 0;
    EX_Stall = 0;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    
    // Now stall
    EX_Stall = 1;
    // Change inputs
    set_id_inputs();
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    check_all_nonzero("REQ_EX_STALL ex_stall_active");
    EX_Stall = 0;
    @(negedge clock);
    
    // EX_Stall with ID_Stall
    set_id_inputs_nonzero();
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    EX_Stall = 1;
    ID_Stall = 1;
    set_id_inputs();
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    check_all_nonzero("REQ_EX_STALL ex_stall_with_id_stall");
    EX_Stall = 0;
    ID_Stall = 0;
    @(negedge clock);
    
    // EX_Stall with flush
    set_id_inputs_nonzero();
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    EX_Stall = 1;
    ID_Flush = 1;
    set_id_inputs();
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    check_all_nonzero("REQ_EX_STALL ex_stall_with_flush");
    EX_Stall = 0;
    ID_Flush = 0;
    @(negedge clock);
    
    // Stall with changed operand
    set_id_inputs_nonzero();
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    EX_Stall = 1;
    ID_ReadData1 = 32'h11111111;
    ID_ReadData2 = 32'h22222222;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_ReadData1 !== 32'h12345678) $fatal(1, "FAIL [REQ_EX_STALL] stall_with_changed_operand: EX_ReadData1 changed");
    if (EX_ReadData2 !== 32'h9ABCDEF0) $fatal(1, "FAIL [REQ_EX_STALL] stall_with_changed_operand: EX_ReadData2 changed");
    EX_Stall = 0;
    @(negedge clock);
    
    $display("REQ_EX_STALL tests passed");
  end
  
  // Test: Normal pass-through
  initial begin
    // Normal operation with data
    set_id_inputs_nonzero();
    ID_Flush = 0;
    ID_Stall = 0;
    EX_Stall = 0;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    check_all_nonzero("REQ_NORMAL_PASS_THROUGH normal_operation");
    
    // Normal with data
    set_id_inputs();
    ID_ReadData1 = 32'hAAAAAAAA;
    ID_ReadData2 = 32'hBBBBBBBB;
    ID_SignExtImm = 17'b0_0000_0000_0000_0001;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_ReadData1 !== 32'hAAAAAAAA) $fatal(1, "FAIL [REQ_NORMAL_PASS_THROUGH] normal_with_data: EX_ReadData1");
    if (EX_ReadData2 !== 32'hBBBBBBBB) $fatal(1, "FAIL [REQ_NORMAL_PASS_THROUGH] normal_with_data: EX_ReadData2");
    if (EX_SignExtImm !== 32'h00000001) $fatal(1, "FAIL [REQ_NORMAL_PASS_THROUGH] normal_with_data: EX_SignExtImm");
    
    // Normal with control
    set_id_inputs();
    ID_ALUOp = 5'b11111;
    ID_MemRead = 1;
    ID_MemWrite = 1;
    ID_RegWrite = 1;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_ALUOp !== 5'b11111) $fatal(1, "FAIL [REQ_NORMAL_PASS_THROUGH] normal_with_control: EX_ALUOp");
    if (EX_MemRead !== 1) $fatal(1, "FAIL [REQ_NORMAL_PASS_THROUGH] normal_with_control: EX_MemRead");
    if (EX_MemWrite !== 1) $fatal(1, "FAIL [REQ_NORMAL_PASS_THROUGH] normal_with_control: EX_MemWrite");
    if (EX_RegWrite !== 1) $fatal(1, "FAIL [REQ_NORMAL_PASS_THROUGH] normal_with_control: EX_RegWrite");
    
    $display("REQ_NORMAL_PASS_THROUGH tests passed");
  end
  
  // Test: ID_Stall or ID_Flush
  initial begin
    // ID_Stall active
    set_id_inputs_nonzero();
    ID_Stall = 1;
    EX_Stall = 0;
    ID_Flush = 0;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    // Check that ALUOp, memory, regwrite, trap, error, register-usage are cleared
    if (EX_ALUOp !== 5'b0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_ALUOp not cleared");
    if (EX_MemRead !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_MemRead not cleared");
    if (EX_MemWrite !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_MemWrite not cleared");
    if (EX_RegWrite !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_RegWrite not cleared");
    if (EX_Trap !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Trap not cleared");
    if (EX_EX_CanErr !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_EX_CanErr not cleared");
    if (EX_M_CanErr !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_M_CanErr not cleared");
    if (EX_WantRsByEX !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_WantRsByEX not cleared");
    if (EX_NeedRsByEX !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_NeedRsByEX not cleared");
    if (EX_WantRtByEX !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_WantRtByEX not cleared");
    if (EX_NeedRtByEX !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_NeedRtByEX not cleared");
    // Check that other signals still pass through
    if (EX_Link !== 1) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Link not passed");
    if (EX_Rs !== 5'b01010) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Rs not passed");
    if (EX_Rt !== 5'b10100) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_Rt not passed");
    if (EX_ReadData1 !== 32'h12345678) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_active: EX_ReadData1 not passed");
    ID_Stall = 0;
    @(negedge clock);
    
    // ID_Flush active
    set_id_inputs_nonzero();
    ID_Flush = 1;
    ID_Stall = 0;
    EX_Stall = 0;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_ALUOp !== 5'b0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_ALUOp not cleared");
    if (EX_MemRead !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_MemRead not cleared");
    if (EX_MemWrite !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_MemWrite not cleared");
    if (EX_RegWrite !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_RegWrite not cleared");
    if (EX_Trap !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_Trap not cleared");
    if (EX_EX_CanErr !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_EX_CanErr not cleared");
    if (EX_M_CanErr !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_M_CanErr not cleared");
    if (EX_WantRsByEX !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_WantRsByEX not cleared");
    if (EX_NeedRsByEX !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_NeedRsByEX not cleared");
    if (EX_WantRtByEX !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_WantRtByEX not cleared");
    if (EX_NeedRtByEX !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_NeedRtByEX not cleared");
    if (EX_Link !== 1) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_Link not passed");
    if (EX_Rs !== 5'b01010) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_active: EX_Rs not passed");
    ID_Flush = 0;
    @(negedge clock);
    
    // ID_Stall with ALUOp
    set_id_inputs_nonzero();
    ID_Stall = 1;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_ALUOp !== 5'b0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop: EX_ALUOp not cleared");
    ID_Stall = 0;
    @(negedge clock);
    
    // ID_Flush with MemRead
    set_id_inputs_nonzero();
    ID_Flush = 1;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_MemRead !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] id_flush_with_memread: EX_MemRead not cleared");
    ID_Flush = 0;
    @(negedge clock);
    
    // Stall with register write
    set_id_inputs_nonzero();
    ID_Stall = 1;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_RegWrite !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] stall_with_register_write: EX_RegWrite not cleared");
    ID_Stall = 0;
    @(negedge clock);
    
    // Flush with memory write
    set_id_inputs_nonzero();
    ID_Flush = 1;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_MemWrite !== 0) $fatal(1, "FAIL [REQ_ID_STALL_OR_FLUSH] flush_with_memory_write: EX_MemWrite not cleared");
    ID_Flush = 0;
    @(negedge clock);
    
    $display("REQ_ID_STALL_OR_FLUSH tests passed");
  end
  
  // Test: Sign extension
  initial begin
    // Positive immediate
    set_id_inputs();
    ID_SignExtImm = 17'b0_0000_0000_0000_0001;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_SignExtImm !== 32'h00000001) $fatal(1, "FAIL [REQ_SIGN_EXTEND_IMMEDIATE] positive_immediate: EX_SignExtImm = %h", EX_SignExtImm);
    
    // Negative immediate
    set_id_inputs();
    ID_SignExtImm = 17'b1_0000_0000_0000_0001;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_SignExtImm !== 32'hFFFF8001) $fatal(1, "FAIL [REQ_SIGN_EXTEND_IMMEDIATE] negative_immediate: EX_SignExtImm = %h", EX_SignExtImm);
    
    // Zero immediate
    set_id_inputs();
    ID_SignExtImm = 17'b0;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_SignExtImm !== 32'h00000000) $fatal(1, "FAIL [REQ_SIGN_EXTEND_IMMEDIATE] zero_immediate: EX_SignExtImm = %h", EX_SignExtImm);
    
    $display("REQ_SIGN_EXTEND_IMMEDIATE tests passed");
  end
  
  // Test: Link register destination
  initial begin
    // Link operation
    set_id_inputs();
    ID_Link = 1;
    ID_RegDst = 0;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_LinkRegDst !== 2'b10) $fatal(1, "FAIL [REQ_LINK_REG_DST] link_operation: EX_LinkRegDst = %b", EX_LinkRegDst);
    
    // rd destination
    set_id_inputs();
    ID_Link = 0;
    ID_RegDst = 1;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_LinkRegDst !== 2'b01) $fatal(1, "FAIL [REQ_LINK_REG_DST] rd_destination: EX_LinkRegDst = %b", EX_LinkRegDst);
    
    // rt destination
    set_id_inputs();
    ID_Link = 0;
    ID_RegDst = 0;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_LinkRegDst !== 2'b00) $fatal(1, "FAIL [REQ_LINK_REG_DST] rt_destination: EX_LinkRegDst = %b", EX_LinkRegDst);
    
    $display("REQ_LINK_REG_DST tests passed");
  end
  
  // Test: Field extraction
  initial begin
    // rd field nonzero
    set_id_inputs();
    ID_SignExtImm = 17'b0_0000_0000_0000_0000;
    // Set bits [15:11] to 10101
    ID_SignExtImm[15:11] = 5'b10101;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_Rd !== 5'b10101) $fatal(1, "FAIL [REQ_EXTRACT_FIELDS] rd_field_nonzero: EX_Rd = %b", EX_Rd);
    
    // shamt field nonzero
    set_id_inputs();
    ID_SignExtImm = 17'b0;
    ID_SignExtImm[10:6] = 5'b01010;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_Shamt !== 5'b01010) $fatal(1, "FAIL [REQ_EXTRACT_FIELDS] shamt_field_nonzero: EX_Shamt = %b", EX_Shamt);
    
    // both fields zero
    set_id_inputs();
    ID_SignExtImm = 17'b0;
    @(negedge clock);
    @(posedge clock);
    @(negedge clock);
    if (EX_Rd !== 5'b0) $fatal(1, "FAIL [REQ_EXTRACT_FIELDS] both_fields_zero: EX_Rd not zero");
    if (EX_Shamt !== 5'b0) $fatal(1, "FAIL [REQ_EXTRACT_FIELDS] both_fields_zero: EX_Shamt not zero");
    
    $display("REQ_EXTRACT_FIELDS tests passed");
  end
  
  // Finish
  initial begin
    #1000;
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
