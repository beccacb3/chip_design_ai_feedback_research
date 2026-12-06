module tb_REQ_EXTRACT_FIELDS;
  reg clock = 0;
  reg reset = 1;
  reg [16:0] imm = 0;
  wire [31:0] ex_imm;
  wire [4:0] ex_rd, ex_shamt;
  wire [1:0] lrd;

  IDEX_Stage dut(
    .clock(clock), .reset(reset), .ID_Flush(1'b0), .ID_Stall(1'b0), .EX_Stall(1'b0),
    .ID_Link(1'b0), .ID_RegDst(1'b0), .ID_ALUSrcImm(1'b0), .ID_ALUOp(5'd0),
    .ID_Movn(1'b0), .ID_Movz(1'b0), .ID_LLSC(1'b0), .ID_MemRead(1'b0),
    .ID_MemWrite(1'b0), .ID_MemByte(1'b0), .ID_MemHalf(1'b0),
    .ID_MemSignExtend(1'b0), .ID_Left(1'b0), .ID_Right(1'b0),
    .ID_RegWrite(1'b0), .ID_MemtoReg(1'b0), .ID_ReverseEndian(1'b0),
    .ID_Rs(5'd0), .ID_Rt(5'd0), .ID_WantRsByEX(1'b0), .ID_NeedRsByEX(1'b0),
    .ID_WantRtByEX(1'b0), .ID_NeedRtByEX(1'b0), .ID_KernelMode(1'b0),
    .ID_RestartPC(32'd0), .ID_IsBDS(1'b0), .ID_Trap(1'b0), .ID_TrapCond(1'b0),
    .ID_EX_CanErr(1'b0), .ID_M_CanErr(1'b0),
    .ID_ReadData1(32'd0), .ID_ReadData2(32'd0), .ID_SignExtImm(imm),
    .EX_Link(), .EX_LinkRegDst(lrd), .EX_ALUSrcImm(), .EX_ALUOp(),
    .EX_Movn(), .EX_Movz(), .EX_LLSC(), .EX_MemRead(), .EX_MemWrite(),
    .EX_MemByte(), .EX_MemHalf(), .EX_MemSignExtend(), .EX_Left(), .EX_Right(),
    .EX_RegWrite(), .EX_MemtoReg(), .EX_ReverseEndian(), .EX_Rs(), .EX_Rt(),
    .EX_WantRsByEX(), .EX_NeedRsByEX(), .EX_WantRtByEX(), .EX_NeedRtByEX(),
    .EX_KernelMode(), .EX_RestartPC(), .EX_IsBDS(), .EX_Trap(), .EX_TrapCond(),
    .EX_EX_CanErr(), .EX_M_CanErr(), .EX_ReadData1(), .EX_ReadData2(),
    .EX_SignExtImm(ex_imm), .EX_Rd(ex_rd), .EX_Shamt(ex_shamt));

  always #5 clock = ~clock;

  task automatic apply_check(input [16:0] v);
    reg [31:0] exp;
    begin
      @(negedge clock);
      imm = v;
      @(negedge clock);
      #1;
      exp = {{15{v[16]}}, v};
      if (ex_imm !== exp)
        $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] SignExtImm %h exp %h", ex_imm, exp);
      if (ex_rd !== ex_imm[15:11])
        $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] Rd %h imm %h", ex_rd, ex_imm);
      if (ex_shamt !== ex_imm[10:6])
        $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] Shamt %h imm %h", ex_shamt, ex_imm);
    end
  endtask

  integer i;
  initial begin
    repeat (2) @(negedge clock);
    reset = 0;
    apply_check({1'b0, 5'b10101, 5'b00000, 6'b0});   // rd nonzero
    apply_check({1'b0, 5'b00000, 5'b11010, 6'b0});   // shamt nonzero
    apply_check(17'd0);                              // both zero
    apply_check({1'b0, 5'b11111, 5'b11111, 6'h3f});  // all ones
    apply_check({1'b1, 5'b01010, 5'b10101, 6'h15});  // negative
    apply_check({1'b1, 5'b00000, 5'b00000, 6'b0});   // negative, fields zero
    for (i = 0; i < 100; i = i + 1)
      apply_check($random);
    $display("PASS: [REQ_EXTRACT_FIELDS]");
    $finish;
  end
endmodule
