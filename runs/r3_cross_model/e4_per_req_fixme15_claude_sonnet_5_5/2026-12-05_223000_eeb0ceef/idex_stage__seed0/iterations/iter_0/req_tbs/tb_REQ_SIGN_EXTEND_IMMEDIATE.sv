module tb_REQ_SIGN_EXTEND_IMMEDIATE;
  reg clock = 0;
  reg reset = 1;
  reg ID_Flush = 0, ID_Stall = 0, EX_Stall = 0;
  reg [16:0] imm = 0;

  wire [1:0] linkrd;
  wire [31:0] sx;
  wire [4:0] rd, shamt;

  IDEX_Stage dut(
    .clock(clock), .reset(reset), .ID_Flush(ID_Flush), .ID_Stall(ID_Stall), .EX_Stall(EX_Stall),
    .ID_Link(1'b0), .ID_RegDst(1'b0), .ID_ALUSrcImm(1'b0), .ID_ALUOp(5'd0),
    .ID_Movn(1'b0), .ID_Movz(1'b0), .ID_LLSC(1'b0), .ID_MemRead(1'b0), .ID_MemWrite(1'b0),
    .ID_MemByte(1'b0), .ID_MemHalf(1'b0), .ID_MemSignExtend(1'b0), .ID_Left(1'b0), .ID_Right(1'b0),
    .ID_RegWrite(1'b0), .ID_MemtoReg(1'b0), .ID_ReverseEndian(1'b0),
    .ID_Rs(5'd0), .ID_Rt(5'd0), .ID_WantRsByEX(1'b0), .ID_NeedRsByEX(1'b0),
    .ID_WantRtByEX(1'b0), .ID_NeedRtByEX(1'b0), .ID_KernelMode(1'b0),
    .ID_RestartPC(32'd0), .ID_IsBDS(1'b0), .ID_Trap(1'b0), .ID_TrapCond(1'b0),
    .ID_EX_CanErr(1'b0), .ID_M_CanErr(1'b0),
    .ID_ReadData1(32'd0), .ID_ReadData2(32'd0), .ID_SignExtImm(imm),
    .EX_Link(), .EX_LinkRegDst(linkrd), .EX_ALUSrcImm(), .EX_ALUOp(), .EX_Movn(), .EX_Movz(),
    .EX_LLSC(), .EX_MemRead(), .EX_MemWrite(), .EX_MemByte(), .EX_MemHalf(), .EX_MemSignExtend(),
    .EX_Left(), .EX_Right(), .EX_RegWrite(), .EX_MemtoReg(), .EX_ReverseEndian(),
    .EX_Rs(), .EX_Rt(), .EX_WantRsByEX(), .EX_NeedRsByEX(), .EX_WantRtByEX(), .EX_NeedRtByEX(),
    .EX_KernelMode(), .EX_RestartPC(), .EX_IsBDS(), .EX_Trap(), .EX_TrapCond(),
    .EX_EX_CanErr(), .EX_M_CanErr(), .EX_ReadData1(), .EX_ReadData2(),
    .EX_SignExtImm(sx), .EX_Rd(rd), .EX_Shamt(shamt)
  );

  always #5 clock = ~clock;

  task apply(input [16:0] v);
    reg [31:0] exp;
    begin
      @(negedge clock);
      imm = v;
      @(posedge clock);
      #1;
      exp = {{15{v[16]}}, v};
      if (sx !== exp)
        $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] imm=%h expected %h got %h", v, exp, sx);
    end
  endtask

  integer i;
  initial begin
    reset = 1;
    repeat (3) @(posedge clock);
    @(negedge clock);
    reset = 0;
    // zero
    apply(17'h00000);
    // positive
    apply(17'h00001);
    apply(17'h07FFF);
    apply(17'h08000);
    apply(17'h0FFFF);
    apply(17'h0AAAA);
    // negative
    apply(17'h10000);
    apply(17'h1FFFF);
    apply(17'h10001);
    apply(17'h18000);
    apply(17'h15555);
    // back to zero
    apply(17'h00000);
    for (i = 0; i < 200; i = i + 1)
      apply($random);
    $display("PASS: [REQ_SIGN_EXTEND_IMMEDIATE]");
    $finish;
  end
endmodule
