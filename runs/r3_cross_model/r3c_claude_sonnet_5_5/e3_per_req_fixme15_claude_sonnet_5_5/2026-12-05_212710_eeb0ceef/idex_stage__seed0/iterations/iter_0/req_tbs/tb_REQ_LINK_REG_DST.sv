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

  task automatic step(input l, input r);
    begin
      @(negedge clock);
      ID_Link = l; ID_RegDst = r;
      ID_Flush = 0; ID_Stall = 0; EX_Stall = 0; reset = 0;
      @(negedge clock);
      #1;
    end
  endtask

  task automatic chk(input [1:0] exp, input [255:0] name);
    begin
      if (EX_LinkRegDst !== exp)
        $fatal(1, "FAIL: [REQ_LINK_REG_DST] %0s expected %b got %b", name, exp, EX_LinkRegDst);
    end
  endtask

  integer i;
  reg [1:0] e;
  initial begin
    reset = 1; ID_Flush = 0; ID_Stall = 0; EX_Stall = 0;
    ID_Link = 0; ID_RegDst = 0;
    repeat (2) @(negedge clock);
    reset = 0;

    for (i = 0; i < 4; i = i + 1) begin
      step(i[1], i[0]);
      e = i[1] ? 2'b10 : (i[0] ? 2'b01 : 2'b00);
      if (EX_Link !== i[1])
        $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_Link mismatch case %0d", i);
      chk(e, "truth table");
    end

    // rd then rt then link then rd again
    step(0, 1); chk(2'b01, "rd_destination");
    step(0, 0); chk(2'b00, "rt_destination");
    step(1, 0); chk(2'b10, "link_operation");
    step(1, 1); chk(2'b10, "link priority over rd");
    step(0, 1); chk(2'b01, "rd after link");

    // EX_Stall holds the previous values
    @(negedge clock);
    EX_Stall = 1; ID_Link = 1; ID_RegDst = 0;
    @(negedge clock); #1;
    chk(2'b01, "hold during EX_Stall");
    EX_Stall = 0;

    // Flush: link must not persist
    step(1, 0); chk(2'b10, "link before flush");
    @(negedge clock);
    ID_Flush = 1; ID_Link = 1; ID_RegDst = 0;
    @(negedge clock); #1;
    if (EX_Link !== 1'b0)
      $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_Link not cleared by flush");
    if (EX_LinkRegDst === 2'b10)
      $fatal(1, "FAIL: [REQ_LINK_REG_DST] link output persists after flush");
    ID_Flush = 0;

    $display("PASS: [REQ_LINK_REG_DST]");
    $finish;
  end
endmodule
