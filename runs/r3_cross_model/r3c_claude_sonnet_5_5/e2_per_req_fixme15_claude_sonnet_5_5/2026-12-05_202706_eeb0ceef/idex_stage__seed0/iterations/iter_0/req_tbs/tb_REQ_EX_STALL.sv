module tb_REQ_EX_STALL;
  reg clock = 0, reset = 0, ID_Flush = 0, ID_Stall = 0, EX_Stall = 0;
  reg ID_Link, ID_RegDst, ID_ALUSrcImm;
  reg [4:0] ID_ALUOp;
  reg ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf,
      ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
  reg [4:0] ID_Rs, ID_Rt;
  reg ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX, ID_KernelMode;
  reg [31:0] ID_RestartPC, ID_ReadData1, ID_ReadData2;
  reg ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
  reg [16:0] ID_SignExtImm;
  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite,
       EX_MemByte, EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite,
       EX_MemtoReg, EX_ReverseEndian, EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX,
       EX_NeedRtByEX, EX_KernelMode, EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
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

  function [255:0] snap(input dummy);
    snap = {EX_Link,EX_LinkRegDst,EX_ALUSrcImm,EX_ALUOp,EX_Movn,EX_Movz,EX_LLSC,EX_MemRead,
      EX_MemWrite,EX_MemByte,EX_MemHalf,EX_MemSignExtend,EX_Left,EX_Right,EX_RegWrite,
      EX_MemtoReg,EX_ReverseEndian,EX_Rs,EX_Rt,EX_WantRsByEX,EX_NeedRsByEX,EX_WantRtByEX,
      EX_NeedRtByEX,EX_KernelMode,EX_RestartPC,EX_IsBDS,EX_Trap,EX_TrapCond,EX_EX_CanErr,
      EX_M_CanErr,EX_ReadData1,EX_ReadData2,EX_SignExtImm,EX_Rd,EX_Shamt};
  endfunction

  task randin;
    begin
      ID_Link=$random; ID_RegDst=$random; ID_ALUSrcImm=$random; ID_ALUOp=$random;
      ID_Movn=$random; ID_Movz=$random; ID_LLSC=$random; ID_MemRead=$random;
      ID_MemWrite=$random; ID_MemByte=$random; ID_MemHalf=$random; ID_MemSignExtend=$random;
      ID_Left=$random; ID_Right=$random; ID_RegWrite=$random; ID_MemtoReg=$random;
      ID_ReverseEndian=$random; ID_Rs=$random; ID_Rt=$random; ID_WantRsByEX=$random;
      ID_NeedRsByEX=$random; ID_WantRtByEX=$random; ID_NeedRtByEX=$random;
      ID_KernelMode=$random; ID_RestartPC=$random; ID_IsBDS=$random; ID_Trap=$random;
      ID_TrapCond=$random; ID_EX_CanErr=$random; ID_M_CanErr=$random;
      ID_ReadData1=$random; ID_ReadData2=$random; ID_SignExtImm=$random;
    end
  endtask

  reg [255:0] base;
  integer i, s;

  task stall_case(input st, input fl, input ex);
    begin
      @(negedge clock);
      ID_Stall=0; ID_Flush=0; EX_Stall=0; randin;
      @(negedge clock);
      base = snap(0);
      for (i=0;i<3;i=i+1) begin
        ID_Stall=st; ID_Flush=fl; EX_Stall=ex; randin;
        @(negedge clock);
        if (snap(0) !== base)
          $fatal(1, "FAIL: [REQ_EX_STALL] state changed during stall (id_stall=%0d flush=%0d) cycle %0d", st, fl, i);
      end
      // release: normal clock must load new inputs
      ID_Stall=0; ID_Flush=0; EX_Stall=0; randin;
      @(negedge clock);
      if (EX_ReadData1 !== ID_ReadData1 || EX_RestartPC !== ID_RestartPC)
        $fatal(1, "FAIL: [REQ_EX_STALL] pipeline did not advance after stall release");
    end
  endtask

  initial begin
    randin;
    reset = 1;
    @(negedge clock); @(negedge clock);
    reset = 0;
    for (s=0; s<4; s=s+1) begin
      stall_case(0,0,1); // ex_stall_active, changed operands
      stall_case(1,0,1); // with ID_Stall
      stall_case(0,1,1); // with flush
      stall_case(1,1,1); // both
    end
    $display("PASS: [REQ_EX_STALL]");
    $finish;
  end
endmodule
