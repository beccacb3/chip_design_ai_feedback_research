module tb_REQ_EXTRACT_FIELDS;
  reg clock = 0;
  reg reset = 1;
  reg [16:0] imm = 0;
  wire [31:0] sei;
  wire [4:0] rd, sh;
  wire [1:0] lrd;
  integer i;

  IDEX_Stage dut(
    .clock(clock), .reset(reset), .ID_Flush(1'b0), .ID_Stall(1'b0), .EX_Stall(1'b0),
    .ID_Link(1'b0), .ID_RegDst(1'b0), .ID_ALUSrcImm(1'b0), .ID_ALUOp(5'd0),
    .ID_Movn(1'b0), .ID_Movz(1'b0), .ID_LLSC(1'b0), .ID_MemRead(1'b0),
    .ID_MemWrite(1'b0), .ID_MemByte(1'b0), .ID_MemHalf(1'b0), .ID_MemSignExtend(1'b0),
    .ID_Left(1'b0), .ID_Right(1'b0), .ID_RegWrite(1'b0), .ID_MemtoReg(1'b0),
    .ID_ReverseEndian(1'b0), .ID_Rs(5'd0), .ID_Rt(5'd0), .ID_WantRsByEX(1'b0),
    .ID_NeedRsByEX(1'b0), .ID_WantRtByEX(1'b0), .ID_NeedRtByEX(1'b0),
    .ID_KernelMode(1'b0), .ID_RestartPC(32'd0), .ID_IsBDS(1'b0), .ID_Trap(1'b0),
    .ID_TrapCond(1'b0), .ID_EX_CanErr(1'b0), .ID_M_CanErr(1'b0),
    .ID_ReadData1(32'd0), .ID_ReadData2(32'd0), .ID_SignExtImm(imm),
    .EX_Link(), .EX_LinkRegDst(lrd), .EX_ALUSrcImm(), .EX_ALUOp(), .EX_Movn(),
    .EX_Movz(), .EX_LLSC(), .EX_MemRead(), .EX_MemWrite(), .EX_MemByte(),
    .EX_MemHalf(), .EX_MemSignExtend(), .EX_Left(), .EX_Right(), .EX_RegWrite(),
    .EX_MemtoReg(), .EX_ReverseEndian(), .EX_Rs(), .EX_Rt(), .EX_WantRsByEX(),
    .EX_NeedRsByEX(), .EX_WantRtByEX(), .EX_NeedRtByEX(), .EX_KernelMode(),
    .EX_RestartPC(), .EX_IsBDS(), .EX_Trap(), .EX_TrapCond(), .EX_EX_CanErr(),
    .EX_M_CanErr(), .EX_ReadData1(), .EX_ReadData2(), .EX_SignExtImm(sei),
    .EX_Rd(rd), .EX_Shamt(sh));

  always #5 clock = ~clock;

  task apply(input [16:0] v);
    begin
      @(negedge clock);
      imm = v;
      @(posedge clock);
      #1;
      if (sei[15:0] !== v[15:0])
        $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] SignExtImm low bits mismatch imm=%h got=%h", v, sei);
      if (rd !== sei[15:11])
        $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Rd mismatch imm=%h exp=%h got=%h", v, sei[15:11], rd);
      if (sh !== sei[10:6])
        $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Shamt mismatch imm=%h exp=%h got=%h", v, sei[10:6], sh);
      if (rd !== v[15:11] || sh !== v[10:6])
        $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] fields differ from input imm=%h rd=%h sh=%h", v, rd, sh);
    end
  endtask

  initial begin
    repeat (2) @(negedge clock);
    reset = 0;
    // rd nonzero, shamt zero
    apply(17'h0_B000);
    apply(17'h0_F800);
    // shamt nonzero, rd zero
    apply(17'h0_07C0);
    apply(17'h0_0040);
    // both nonzero
    apply(17'h0_A5C0);
    // both zero
    apply(17'h0_0000);
    apply(17'h0_003F);
    // walking ones
    for (i = 0; i < 17; i = i + 1) apply(17'd1 << i);
    // all ones
    apply(17'h1_FFFF);
    // random
    for (i = 0; i < 30; i = i + 1) apply($random);
    $display("PASS: [REQ_EXTRACT_FIELDS]");
    $finish;
  end
endmodule
