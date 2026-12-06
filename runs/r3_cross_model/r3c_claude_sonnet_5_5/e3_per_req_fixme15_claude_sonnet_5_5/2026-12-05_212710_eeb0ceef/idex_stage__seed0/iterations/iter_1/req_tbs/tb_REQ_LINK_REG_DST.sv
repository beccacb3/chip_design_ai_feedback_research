module tb_REQ_LINK_REG_DST;
  reg clock = 0;
  reg reset, ID_Flush, ID_Stall, EX_Stall;
  reg ID_Link, ID_RegDst;
  wire EX_Link;
  wire [1:0] EX_LinkRegDst;
  wire EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite;
  wire EX_MemByte, EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right;
  wire EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
  wire [4:0] EX_ALUOp, EX_Rs, EX_Rt, EX_Rd, EX_Shamt;
  wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX, EX_KernelMode;
  wire [31:0] EX_RestartPC, EX_ReadData1, EX_ReadData2, EX_SignExtImm;
  wire EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;

  IDEX_Stage dut(
    .clock(clock), .reset(reset), .ID_Flush(ID_Flush), .ID_Stall(ID_Stall),
    .EX_Stall(EX_Stall), .ID_Link(ID_Link), .ID_RegDst(ID_RegDst),
    .ID_ALUSrcImm(1'b0), .ID_ALUOp(5'd0), .ID_Movn(1'b0), .ID_Movz(1'b0),
    .ID_LLSC(1'b0), .ID_MemRead(1'b0), .ID_MemWrite(1'b0), .ID_MemByte(1'b0),
    .ID_MemHalf(1'b0), .ID_MemSignExtend(1'b0), .ID_Left(1'b0), .ID_Right(1'b0),
    .ID_RegWrite(1'b0), .ID_MemtoReg(1'b0), .ID_ReverseEndian(1'b0),
    .ID_Rs(5'd0), .ID_Rt(5'd0), .ID_WantRsByEX(1'b0), .ID_NeedRsByEX(1'b0),
    .ID_WantRtByEX(1'b0), .ID_NeedRtByEX(1'b0), .ID_KernelMode(1'b0),
    .ID_RestartPC(32'd0), .ID_IsBDS(1'b0), .ID_Trap(1'b0), .ID_TrapCond(1'b0),
    .ID_EX_CanErr(1'b0), .ID_M_CanErr(1'b0), .ID_ReadData1(32'd0),
    .ID_ReadData2(32'd0), .ID_SignExtImm(17'd0),
    .EX_Link(EX_Link), .EX_LinkRegDst(EX_LinkRegDst), .EX_ALUSrcImm(EX_ALUSrcImm),
    .EX_ALUOp(EX_ALUOp), .EX_Movn(EX_Movn), .EX_Movz(EX_Movz), .EX_LLSC(EX_LLSC),
    .EX_MemRead(EX_MemRead), .EX_MemWrite(EX_MemWrite), .EX_MemByte(EX_MemByte),
    .EX_MemHalf(EX_MemHalf), .EX_MemSignExtend(EX_MemSignExtend),
    .EX_Left(EX_Left), .EX_Right(EX_Right), .EX_RegWrite(EX_RegWrite),
    .EX_MemtoReg(EX_MemtoReg), .EX_ReverseEndian(EX_ReverseEndian),
    .EX_Rs(EX_Rs), .EX_Rt(EX_Rt), .EX_WantRsByEX(EX_WantRsByEX),
    .EX_NeedRsByEX(EX_NeedRsByEX), .EX_WantRtByEX(EX_WantRtByEX),
    .EX_NeedRtByEX(EX_NeedRtByEX), .EX_KernelMode(EX_KernelMode),
    .EX_RestartPC(EX_RestartPC), .EX_IsBDS(EX_IsBDS), .EX_Trap(EX_Trap),
    .EX_TrapCond(EX_TrapCond), .EX_EX_CanErr(EX_EX_CanErr),
    .EX_M_CanErr(EX_M_CanErr), .EX_ReadData1(EX_ReadData1),
    .EX_ReadData2(EX_ReadData2), .EX_SignExtImm(EX_SignExtImm),
    .EX_Rd(EX_Rd), .EX_Shamt(EX_Shamt));

  always #5 clock = ~clock;

  // Apply inputs at negedge, let one posedge capture them, then sample.
  task automatic step(input l, input r);
    begin
      @(negedge clock);
      ID_Link = l; ID_RegDst = r;
      ID_Flush = 0; ID_Stall = 0; EX_Stall = 0; reset = 0;
      @(negedge clock);
      #1;
    end
  endtask

  task automatic chk(input l, input r, input [255:0] name);
    reg [1:0] exp;
    begin
      exp = l ? 2'b10 : (r ? 2'b01 : 2'b00);
      if (EX_Link !== l)
        $fatal(1, "FAIL: [REQ_LINK_REG_DST] %0s EX_Link expected %b got %b", name, l, EX_Link);
      if (EX_LinkRegDst !== exp)
        $fatal(1, "FAIL: [REQ_LINK_REG_DST] %0s expected %b got %b", name, exp, EX_LinkRegDst);
    end
  endtask

  integer i;
  reg [1:0] held;
  initial begin
    reset = 1; ID_Flush = 0; ID_Stall = 0; EX_Stall = 0;
    ID_Link = 0; ID_RegDst = 0;
    repeat (2) @(negedge clock);
    reset = 0;

    // Full truth table, both orders
    for (i = 0; i < 4; i = i + 1) begin
      step(i[1], i[0]);
      chk(i[1], i[0], "truth table fwd");
    end
    for (i = 3; i >= 0; i = i - 1) begin
      step(i[1], i[0]);
      chk(i[1], i[0], "truth table rev");
    end

    step(0, 1); chk(0, 1, "rd_destination");
    step(0, 0); chk(0, 0, "rt_destination");
    step(1, 0); chk(1, 0, "link_operation");
    step(1, 1); chk(1, 1, "link priority over rd");
    step(0, 1); chk(0, 1, "rd after link");
    step(0, 0); chk(0, 0, "rt after rd");

    // EX_Stall holds the current output
    step(0, 1);
    held = EX_LinkRegDst;
    @(negedge clock);
    EX_Stall = 1; ID_Link = 1; ID_RegDst = 0;
    @(negedge clock); #1;
    if (EX_LinkRegDst !== held)
      $fatal(1, "FAIL: [REQ_LINK_REG_DST] output changed during EX_Stall");
    EX_Stall = 0;

    // Normal operation resumes after stall
    step(1, 0); chk(1, 0, "link after stall");
    step(0, 0); chk(0, 0, "rt after link");

    $display("PASS: [REQ_LINK_REG_DST]");
    $finish;
  end
endmodule
