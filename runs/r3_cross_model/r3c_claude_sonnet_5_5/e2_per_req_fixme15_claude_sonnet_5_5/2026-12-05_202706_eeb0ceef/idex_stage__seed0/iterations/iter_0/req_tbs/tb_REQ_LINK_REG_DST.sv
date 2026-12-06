module tb_REQ_LINK_REG_DST;
  reg clock = 0;
  reg reset = 1;
  reg ID_Flush = 0, ID_Stall = 0, EX_Stall = 0;
  reg ID_Link = 0, ID_RegDst = 0;
  wire EX_Link;
  wire [1:0] EX_LinkRegDst;

  IDEX_Stage dut(
    .clock(clock), .reset(reset),
    .ID_Flush(ID_Flush), .ID_Stall(ID_Stall), .EX_Stall(EX_Stall),
    .ID_Link(ID_Link), .ID_RegDst(ID_RegDst),
    .ID_ALUSrcImm(1'b0), .ID_ALUOp(5'd0), .ID_Movn(1'b0), .ID_Movz(1'b0),
    .ID_LLSC(1'b0), .ID_MemRead(1'b0), .ID_MemWrite(1'b0), .ID_MemByte(1'b0),
    .ID_MemHalf(1'b0), .ID_MemSignExtend(1'b0), .ID_Left(1'b0), .ID_Right(1'b0),
    .ID_RegWrite(1'b0), .ID_MemtoReg(1'b0), .ID_ReverseEndian(1'b0),
    .ID_Rs(5'd0), .ID_Rt(5'd0), .ID_WantRsByEX(1'b0), .ID_NeedRsByEX(1'b0),
    .ID_WantRtByEX(1'b0), .ID_NeedRtByEX(1'b0), .ID_KernelMode(1'b0),
    .ID_RestartPC(32'd0), .ID_IsBDS(1'b0), .ID_Trap(1'b0), .ID_TrapCond(1'b0),
    .ID_EX_CanErr(1'b0), .ID_M_CanErr(1'b0),
    .ID_ReadData1(32'd0), .ID_ReadData2(32'd0), .ID_SignExtImm(17'd0),
    .EX_Link(EX_Link), .EX_LinkRegDst(EX_LinkRegDst),
    .EX_ALUSrcImm(), .EX_ALUOp(), .EX_Movn(), .EX_Movz(), .EX_LLSC(),
    .EX_MemRead(), .EX_MemWrite(), .EX_MemByte(), .EX_MemHalf(),
    .EX_MemSignExtend(), .EX_Left(), .EX_Right(), .EX_RegWrite(),
    .EX_MemtoReg(), .EX_ReverseEndian(), .EX_Rs(), .EX_Rt(),
    .EX_WantRsByEX(), .EX_NeedRsByEX(), .EX_WantRtByEX(), .EX_NeedRtByEX(),
    .EX_KernelMode(), .EX_RestartPC(), .EX_IsBDS(), .EX_Trap(),
    .EX_TrapCond(), .EX_EX_CanErr(), .EX_M_CanErr(), .EX_ReadData1(),
    .EX_ReadData2(), .EX_SignExtImm(), .EX_Rd(), .EX_Shamt());

  always #5 clock = ~clock;

  task automatic apply(input l, input r);
    reg [1:0] exp;
    begin
      @(negedge clock);
      ID_Link = l; ID_RegDst = r;
      @(posedge clock);
      #2;
      if (EX_Link !== l)
        $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_Link mismatch link=%b", l);
      exp = l ? 2'b10 : (r ? 2'b01 : 2'b00);
      if (EX_LinkRegDst !== exp)
        $fatal(1, "FAIL: [REQ_LINK_REG_DST] link=%b regdst=%b got %b exp %b",
               l, r, EX_LinkRegDst, exp);
    end
  endtask

  integer i;
  initial begin
    repeat (2) @(negedge clock);
    reset = 0;
    apply(0, 0);  // rt destination
    apply(0, 1);  // rd destination
    apply(1, 0);  // link
    apply(1, 1);  // link has priority over rd
    apply(0, 1);
    apply(0, 0);
    for (i = 0; i < 16; i = i + 1) apply(i[0], i[1]);
    $display("PASS: [REQ_LINK_REG_DST]");
    $finish;
  end
endmodule
