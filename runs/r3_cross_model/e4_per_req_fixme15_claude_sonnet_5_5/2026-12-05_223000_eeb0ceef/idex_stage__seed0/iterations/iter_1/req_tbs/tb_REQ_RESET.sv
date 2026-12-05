`timescale 1ns/1ps
module tb_REQ_RESET;
  reg clock = 0;
  reg reset, ID_Flush, ID_Stall, EX_Stall;
  reg ID_Link, ID_RegDst, ID_ALUSrcImm;
  reg [4:0] ID_ALUOp;
  reg ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf;
  reg ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
  reg [4:0] ID_Rs, ID_Rt;
  reg ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX, ID_KernelMode;
  reg [31:0] ID_RestartPC;
  reg ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
  reg [31:0] ID_ReadData1, ID_ReadData2;
  reg [16:0] ID_SignExtImm;

  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite;
  wire EX_MemByte, EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite;
  wire EX_MemtoReg, EX_ReverseEndian, EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX;
  wire EX_NeedRtByEX, EX_KernelMode, EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
  wire [1:0] EX_LinkRegDst;
  wire [4:0] EX_ALUOp, EX_Rs, EX_Rt, EX_Rd, EX_Shamt;
  wire [31:0] EX_RestartPC, EX_ReadData1, EX_ReadData2, EX_SignExtImm;

  IDEX_Stage dut(.clock(clock),.reset(reset),.ID_Flush(ID_Flush),.ID_Stall(ID_Stall),.EX_Stall(EX_Stall),
    .ID_Link(ID_Link),.ID_RegDst(ID_RegDst),.ID_ALUSrcImm(ID_ALUSrcImm),.ID_ALUOp(ID_ALUOp),
    .ID_Movn(ID_Movn),.ID_Movz(ID_Movz),.ID_LLSC(ID_LLSC),.ID_MemRead(ID_MemRead),.ID_MemWrite(ID_MemWrite),
    .ID_MemByte(ID_MemByte),.ID_MemHalf(ID_MemHalf),.ID_MemSignExtend(ID_MemSignExtend),.ID_Left(ID_Left),
    .ID_Right(ID_Right),.ID_RegWrite(ID_RegWrite),.ID_MemtoReg(ID_MemtoReg),.ID_ReverseEndian(ID_ReverseEndian),
    .ID_Rs(ID_Rs),.ID_Rt(ID_Rt),.ID_WantRsByEX(ID_WantRsByEX),.ID_NeedRsByEX(ID_NeedRsByEX),
    .ID_WantRtByEX(ID_WantRtByEX),.ID_NeedRtByEX(ID_NeedRtByEX),.ID_KernelMode(ID_KernelMode),
    .ID_RestartPC(ID_RestartPC),.ID_IsBDS(ID_IsBDS),.ID_Trap(ID_Trap),.ID_TrapCond(ID_TrapCond),
    .ID_EX_CanErr(ID_EX_CanErr),.ID_M_CanErr(ID_M_CanErr),.ID_ReadData1(ID_ReadData1),
    .ID_ReadData2(ID_ReadData2),.ID_SignExtImm(ID_SignExtImm),
    .EX_Link(EX_Link),.EX_LinkRegDst(EX_LinkRegDst),.EX_ALUSrcImm(EX_ALUSrcImm),.EX_ALUOp(EX_ALUOp),
    .EX_Movn(EX_Movn),.EX_Movz(EX_Movz),.EX_LLSC(EX_LLSC),.EX_MemRead(EX_MemRead),.EX_MemWrite(EX_MemWrite),
    .EX_MemByte(EX_MemByte),.EX_MemHalf(EX_MemHalf),.EX_MemSignExtend(EX_MemSignExtend),.EX_Left(EX_Left),
    .EX_Right(EX_Right),.EX_RegWrite(EX_RegWrite),.EX_MemtoReg(EX_MemtoReg),.EX_ReverseEndian(EX_ReverseEndian),
    .EX_Rs(EX_Rs),.EX_Rt(EX_Rt),.EX_WantRsByEX(EX_WantRsByEX),.EX_NeedRsByEX(EX_NeedRsByEX),
    .EX_WantRtByEX(EX_WantRtByEX),.EX_NeedRtByEX(EX_NeedRtByEX),.EX_KernelMode(EX_KernelMode),
    .EX_RestartPC(EX_RestartPC),.EX_IsBDS(EX_IsBDS),.EX_Trap(EX_Trap),.EX_TrapCond(EX_TrapCond),
    .EX_EX_CanErr(EX_EX_CanErr),.EX_M_CanErr(EX_M_CanErr),.EX_ReadData1(EX_ReadData1),
    .EX_ReadData2(EX_ReadData2),.EX_SignExtImm(EX_SignExtImm),.EX_Rd(EX_Rd),.EX_Shamt(EX_Shamt));

  always #5 clock = ~clock;

  task set_ones;
    begin
      ID_Link=1; ID_RegDst=1; ID_ALUSrcImm=1; ID_ALUOp=5'h1F; ID_Movn=1; ID_Movz=1;
      ID_LLSC=1; ID_MemRead=1; ID_MemWrite=1; ID_MemByte=1; ID_MemHalf=1;
      ID_MemSignExtend=1; ID_Left=1; ID_Right=1; ID_RegWrite=1; ID_MemtoReg=1;
      ID_ReverseEndian=1; ID_Rs=5'h1F; ID_Rt=5'h15; ID_WantRsByEX=1; ID_NeedRsByEX=1;
      ID_WantRtByEX=1; ID_NeedRtByEX=1; ID_KernelMode=1; ID_RestartPC=32'hDEADBEE4;
      ID_IsBDS=1; ID_Trap=1; ID_TrapCond=1; ID_EX_CanErr=1; ID_M_CanErr=1;
      ID_ReadData1=32'hA5A5A5A5; ID_ReadData2=32'h5A5A5A5A; ID_SignExtImm=17'h1ABCD;
    end
  endtask

  task chk(input [255:0] name, input [31:0] v);
    begin
      if (v !== 32'd0) $fatal(1, "FAIL: [REQ_RESET] %0s not zero (%h)", name, v);
    end
  endtask

  task check_all;
    begin
      chk("Link", EX_Link); chk("LinkRegDst", EX_LinkRegDst); chk("ALUSrcImm", EX_ALUSrcImm);
      chk("ALUOp", EX_ALUOp); chk("Movn", EX_Movn); chk("Movz", EX_Movz); chk("LLSC", EX_LLSC);
      chk("MemRead", EX_MemRead); chk("MemWrite", EX_MemWrite); chk("MemByte", EX_MemByte);
      chk("MemHalf", EX_MemHalf); chk("MemSignExtend", EX_MemSignExtend); chk("Left", EX_Left);
      chk("Right", EX_Right); chk("RegWrite", EX_RegWrite); chk("MemtoReg", EX_MemtoReg);
      chk("ReverseEndian", EX_ReverseEndian); chk("Rs", EX_Rs); chk("Rt", EX_Rt);
      chk("WantRs", EX_WantRsByEX); chk("NeedRs", EX_NeedRsByEX); chk("WantRt", EX_WantRtByEX);
      chk("NeedRt", EX_NeedRtByEX); chk("KernelMode", EX_KernelMode); chk("RestartPC", EX_RestartPC);
      chk("IsBDS", EX_IsBDS); chk("Trap", EX_Trap); chk("TrapCond", EX_TrapCond);
      chk("EX_CanErr", EX_EX_CanErr); chk("M_CanErr", EX_M_CanErr); chk("ReadData1", EX_ReadData1);
      chk("ReadData2", EX_ReadData2); chk("SignExtImm", EX_SignExtImm); chk("Rd", EX_Rd);
      chk("Shamt", EX_Shamt);
    end
  endtask

  // load nonzero state, then apply reset with given stall/flush
  task do_case(input f, input is, input es);
    begin
      @(negedge clock);
      reset=0; ID_Flush=0; ID_Stall=0; EX_Stall=0; set_ones;
      @(negedge clock);
      @(negedge clock);
      if (EX_ReadData1 === 32'd0 && EX_RestartPC === 32'd0)
        $fatal(1, "FAIL: [REQ_RESET] setup did not load nonzero state");
      reset=1; ID_Flush=f; ID_Stall=is; EX_Stall=es;
      @(negedge clock);
      #1 check_all;
      @(negedge clock);
      #1 check_all;
      reset=0; ID_Flush=0; ID_Stall=0; EX_Stall=0;
    end
  endtask

  integer i;
  initial begin
    reset=0; ID_Flush=0; ID_Stall=0; EX_Stall=0; set_ones;
    // reset_active
    do_case(0,0,0);
    // reset_with_stall
    do_case(0,0,1);
    do_case(0,1,0);
    do_case(0,1,1);
    // reset_with_flush
    do_case(1,0,0);
    do_case(1,1,0);
    do_case(1,0,1);
    do_case(1,1,1);
    // repeat reset_active
    for (i=0;i<2;i=i+1) do_case(0,0,0);
    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
