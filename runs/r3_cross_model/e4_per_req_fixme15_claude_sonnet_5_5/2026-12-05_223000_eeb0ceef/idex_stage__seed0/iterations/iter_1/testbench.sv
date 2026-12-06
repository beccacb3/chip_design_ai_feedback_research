`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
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
      if (v !== 32'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s not zero (%h)", name, v); end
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] setup did not load nonzero state"); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_EX_STALL =====
module tb_REQ_EX_STALL;
    reg __req_done = 1'b0;
  reg clock=0, reset=1, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link=0, ID_RegDst=0, ID_ALUSrcImm=0; reg [4:0] ID_ALUOp=0;
  reg ID_Movn=0, ID_Movz=0, ID_LLSC=0, ID_MemRead=0, ID_MemWrite=0, ID_MemByte=0, ID_MemHalf=0;
  reg ID_MemSignExtend=0, ID_Left=0, ID_Right=0, ID_RegWrite=0, ID_MemtoReg=0, ID_ReverseEndian=0;
  reg [4:0] ID_Rs=0, ID_Rt=0;
  reg ID_WantRsByEX=0, ID_NeedRsByEX=0, ID_WantRtByEX=0, ID_NeedRtByEX=0, ID_KernelMode=0;
  reg [31:0] ID_RestartPC=0; reg ID_IsBDS=0, ID_Trap=0, ID_TrapCond=0, ID_EX_CanErr=0, ID_M_CanErr=0;
  reg [31:0] ID_ReadData1=0, ID_ReadData2=0; reg [16:0] ID_SignExtImm=0;
  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite, EX_MemByte, EX_MemHalf;
  wire EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
  wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX, EX_KernelMode;
  wire EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
  wire [1:0] EX_LinkRegDst; wire [4:0] EX_ALUOp, EX_Rs, EX_Rt, EX_Rd, EX_Shamt;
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

  wire [255:0] snap_w = {EX_Link,EX_LinkRegDst,EX_ALUSrcImm,EX_ALUOp,EX_Movn,EX_Movz,EX_LLSC,EX_MemRead,
    EX_MemWrite,EX_MemByte,EX_MemHalf,EX_MemSignExtend,EX_Left,EX_Right,EX_RegWrite,EX_MemtoReg,
    EX_ReverseEndian,EX_Rs,EX_Rt,EX_WantRsByEX,EX_NeedRsByEX,EX_WantRtByEX,EX_NeedRtByEX,EX_KernelMode,
    EX_IsBDS,EX_Trap,EX_TrapCond,EX_EX_CanErr,EX_M_CanErr,EX_Rd,EX_Shamt,
    EX_RestartPC,EX_ReadData1,EX_ReadData2,EX_SignExtImm};

  always #5 clock=~clock;
  reg [255:0] held_snap;
  reg [31:0] exp_pc, exp_rd1, exp_rd2;
  reg [4:0]  exp_rs, exp_rt;

  // Load an instruction through a legal non-stalled cycle
  task load(input integer k);
    reg [4:0] kk;
    begin
      kk = k;
      @(negedge clock);
      reset=0; EX_Stall=0; ID_Stall=0; ID_Flush=0;
      ID_Link=kk[0]; ID_RegDst=~kk[0]; ID_ALUSrcImm=1; ID_ALUOp=5'h15+kk; ID_Movn=kk[1]; ID_Movz=~kk[1];
      ID_LLSC=1; ID_MemRead=1; ID_MemWrite=kk[0]; ID_MemByte=1; ID_MemHalf=kk[1]; ID_MemSignExtend=1;
      ID_Left=kk[0]; ID_Right=1; ID_RegWrite=1; ID_MemtoReg=1; ID_ReverseEndian=kk[1];
      ID_Rs=5'h11+kk; ID_Rt=5'h0a+kk; ID_WantRsByEX=1; ID_NeedRsByEX=kk[0]; ID_WantRtByEX=1; ID_NeedRtByEX=1;
      ID_KernelMode=1; ID_RestartPC=32'hA5A50000+k; ID_IsBDS=1; ID_Trap=kk[0]; ID_TrapCond=1;
      ID_EX_CanErr=1; ID_M_CanErr=kk[1]; ID_ReadData1=32'h12345678+k; ID_ReadData2=32'h9abcdef0+k;
      ID_SignExtImm=17'h1ABCD+k;
      exp_pc=32'hA5A50000+k; exp_rd1=32'h12345678+k; exp_rd2=32'h9abcdef0+k;
      exp_rs=5'h11+kk; exp_rt=5'h0a+kk;
      @(posedge clock); #1;
      if (^snap_w === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] X/Z on outputs after load %0d", k); end
      if (EX_RestartPC !== exp_pc || EX_ReadData1 !== exp_rd1 || EX_ReadData2 !== exp_rd2 ||
          EX_Rs !== exp_rs || EX_Rt !== exp_rt)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] load %0d did not take effect", k); end
    end
  endtask

  // Assert EX_Stall with changing ID operands; outputs must hold
  task stall(input integer s, input integer f, input integer k);
    reg [4:0] kk;
    integer i;
    begin
      kk = k;
      @(negedge clock);
      held_snap = snap_w;
      EX_Stall=1; ID_Stall=s; ID_Flush=f;
      ID_Link=kk[0]; ID_RegDst=kk[1]; ID_ALUSrcImm=0; ID_ALUOp=5'h0A^kk; ID_Movn=1; ID_Movz=0;
      ID_LLSC=0; ID_MemRead=0; ID_MemWrite=1; ID_MemByte=0; ID_MemHalf=0; ID_MemSignExtend=0;
      ID_Left=0; ID_Right=0; ID_RegWrite=0; ID_MemtoReg=0; ID_ReverseEndian=1;
      ID_Rs=5'h1f-kk; ID_Rt=5'h03+kk; ID_WantRsByEX=0; ID_NeedRsByEX=0; ID_WantRtByEX=0; ID_NeedRtByEX=0;
      ID_KernelMode=0; ID_RestartPC=32'hDEAD0000+k; ID_IsBDS=0; ID_Trap=1; ID_TrapCond=0;
      ID_EX_CanErr=0; ID_M_CanErr=1; ID_ReadData1=32'hFFFF0000+k; ID_ReadData2=32'h0000FFFF-k;
      ID_SignExtImm=17'h00123+k;
      for (i=0; i<3; i=i+1) begin
        @(posedge clock); #1;
        if (snap_w !== held_snap)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] outputs changed during EX_Stall (id_stall=%0d flush=%0d cycle=%0d)", s, f, i); end
        if (EX_RestartPC !== exp_pc || EX_ReadData1 !== exp_rd1 || EX_ReadData2 !== exp_rd2 ||
            EX_Rs !== exp_rs || EX_Rt !== exp_rt)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] held values differ from loaded instruction (id_stall=%0d flush=%0d)", s, f); end
        // change operands again mid-stall
        @(negedge clock);
        ID_ReadData1 = ID_ReadData1 ^ 32'h0F0F0F0F;
        ID_RestartPC = ID_RestartPC + 32'h4;
        ID_Rs = ~ID_Rs;
        ID_SignExtImm = ~ID_SignExtImm;
      end
    end
  endtask

  initial begin
    repeat (2) @(posedge clock);
    #1;
    load(0);
    stall(0,0,1);   // ex_stall_active
    stall(1,0,2);   // with ID_Stall
    stall(0,1,3);   // with flush
    stall(1,1,4);   // with both
    load(5);        // release: new data advances
    if (EX_RestartPC !== 32'hA5A50005 || EX_ReadData2 !== 32'h9abcdef5)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] pipeline did not advance after stall release"); end
    stall(0,0,6);   // stall_with_changed_operand
    load(7);
    if (EX_ReadData1 !== 32'h1234567F)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] no advance after second stall"); end
    stall(0,1,8);
    load(9);
    if (EX_ReadData1 !== 32'h12345681)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] no advance after flush+stall"); end
    $display("PASS: [REQ_EX_STALL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_NORMAL_PASS_THROUGH =====
module tb_REQ_NORMAL_PASS_THROUGH;
    reg __req_done = 1'b0;
  reg clock=0, reset=0, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link,ID_RegDst,ID_ALUSrcImm,ID_Movn,ID_Movz,ID_LLSC,ID_MemRead,ID_MemWrite;
  reg ID_MemByte,ID_MemHalf,ID_MemSignExtend,ID_Left,ID_Right,ID_RegWrite,ID_MemtoReg,ID_ReverseEndian;
  reg [4:0] ID_ALUOp,ID_Rs,ID_Rt;
  reg ID_WantRsByEX,ID_NeedRsByEX,ID_WantRtByEX,ID_NeedRtByEX,ID_KernelMode;
  reg [31:0] ID_RestartPC,ID_ReadData1,ID_ReadData2;
  reg ID_IsBDS,ID_Trap,ID_TrapCond,ID_EX_CanErr,ID_M_CanErr;
  reg [16:0] ID_SignExtImm;
  wire EX_Link,EX_ALUSrcImm,EX_Movn,EX_Movz,EX_LLSC,EX_MemRead,EX_MemWrite,EX_MemByte,EX_MemHalf;
  wire EX_MemSignExtend,EX_Left,EX_Right,EX_RegWrite,EX_MemtoReg,EX_ReverseEndian;
  wire [1:0] EX_LinkRegDst;
  wire [4:0] EX_ALUOp,EX_Rs,EX_Rt,EX_Rd,EX_Shamt;
  wire EX_WantRsByEX,EX_NeedRsByEX,EX_WantRtByEX,EX_NeedRtByEX,EX_KernelMode;
  wire [31:0] EX_RestartPC,EX_ReadData1,EX_ReadData2,EX_SignExtImm;
  wire EX_IsBDS,EX_Trap,EX_TrapCond,EX_EX_CanErr,EX_M_CanErr;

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

  always #5 clock=~clock;

  integer i, errs=0;
  reg [31:0] r;
  reg [31:0] expimm;
  reg [1:0] explink;

  task chk1(input a, input b, input [255:0] n);
    if (a!==b) begin if (!__req_done) $fatal(1,"FAIL: [REQ_NORMAL_PASS_THROUGH] mismatch %0s got %b exp %b",n,a,b); end
  endtask
  task chkv(input [31:0] a, input [31:0] b, input [255:0] n);
    if (a!==b) begin if (!__req_done) $fatal(1,"FAIL: [REQ_NORMAL_PASS_THROUGH] mismatch %0s got %h exp %h",n,a,b); end
  endtask

  task randomize_in(input integer mode);
    begin
      if (mode==0) begin r=32'h0; end
      else if (mode==1) begin r=32'hFFFFFFFF; end
      else r=$random;
      {ID_Link,ID_RegDst,ID_ALUSrcImm,ID_Movn,ID_Movz,ID_LLSC,ID_MemRead,ID_MemWrite}=(mode==0)?8'h0:(mode==1)?8'hFF:$random;
      {ID_MemByte,ID_MemHalf,ID_MemSignExtend,ID_Left,ID_Right,ID_RegWrite,ID_MemtoReg,ID_ReverseEndian}=(mode==0)?8'h0:(mode==1)?8'hFF:$random;
      {ID_WantRsByEX,ID_NeedRsByEX,ID_WantRtByEX,ID_NeedRtByEX,ID_KernelMode}=(mode==0)?5'h0:(mode==1)?5'h1F:$random;
      {ID_IsBDS,ID_Trap,ID_TrapCond,ID_EX_CanErr,ID_M_CanErr}=(mode==0)?5'h0:(mode==1)?5'h1F:$random;
      ID_ALUOp=(mode==0)?0:(mode==1)?5'h1F:$random;
      ID_Rs=(mode==0)?0:(mode==1)?5'h1F:$random;
      ID_Rt=(mode==0)?0:(mode==1)?5'h1F:$random;
      ID_RestartPC=(mode==0)?0:(mode==1)?32'hFFFFFFFF:$random;
      ID_ReadData1=(mode==0)?0:(mode==1)?32'hFFFFFFFF:$random;
      ID_ReadData2=(mode==0)?0:(mode==1)?32'hFFFFFFFF:$random;
      ID_SignExtImm=(mode==0)?17'h0:(mode==1)?17'h1FFFF:$random;
    end
  endtask

  task cycle_check;
    begin
      @(negedge clock);
      // inputs already applied before this negedge; capture at next posedge
      @(posedge clock);
      #2;
      chk1(EX_Link,ID_Link,"Link"); chk1(EX_ALUSrcImm,ID_ALUSrcImm,"ALUSrcImm");
      chkv(EX_ALUOp,ID_ALUOp,"ALUOp"); chk1(EX_Movn,ID_Movn,"Movn"); chk1(EX_Movz,ID_Movz,"Movz");
      chk1(EX_LLSC,ID_LLSC,"LLSC"); chk1(EX_MemRead,ID_MemRead,"MemRead"); chk1(EX_MemWrite,ID_MemWrite,"MemWrite");
      chk1(EX_MemByte,ID_MemByte,"MemByte"); chk1(EX_MemHalf,ID_MemHalf,"MemHalf");
      chk1(EX_MemSignExtend,ID_MemSignExtend,"MemSignExtend"); chk1(EX_Left,ID_Left,"Left");
      chk1(EX_Right,ID_Right,"Right"); chk1(EX_RegWrite,ID_RegWrite,"RegWrite");
      chk1(EX_MemtoReg,ID_MemtoReg,"MemtoReg"); chk1(EX_ReverseEndian,ID_ReverseEndian,"ReverseEndian");
      chkv(EX_Rs,ID_Rs,"Rs"); chkv(EX_Rt,ID_Rt,"Rt");
      chk1(EX_WantRsByEX,ID_WantRsByEX,"WantRs"); chk1(EX_NeedRsByEX,ID_NeedRsByEX,"NeedRs");
      chk1(EX_WantRtByEX,ID_WantRtByEX,"WantRt"); chk1(EX_NeedRtByEX,ID_NeedRtByEX,"NeedRt");
      chk1(EX_KernelMode,ID_KernelMode,"KernelMode");
      chkv(EX_RestartPC,ID_RestartPC,"RestartPC");
      chk1(EX_IsBDS,ID_IsBDS,"IsBDS"); chk1(EX_Trap,ID_Trap,"Trap"); chk1(EX_TrapCond,ID_TrapCond,"TrapCond");
      chk1(EX_EX_CanErr,ID_EX_CanErr,"EX_CanErr"); chk1(EX_M_CanErr,ID_M_CanErr,"M_CanErr");
      chkv(EX_ReadData1,ID_ReadData1,"ReadData1"); chkv(EX_ReadData2,ID_ReadData2,"ReadData2");
      expimm={{15{ID_SignExtImm[16]}},ID_SignExtImm};
      chkv(EX_SignExtImm,expimm,"SignExtImm");
      chkv(EX_Rd,expimm[15:11],"Rd"); chkv(EX_Shamt,expimm[10:6],"Shamt");
      explink=ID_Link?2'b10:(ID_RegDst?2'b01:2'b00);
      chkv(EX_LinkRegDst,explink,"LinkRegDst");
    end
  endtask

  initial begin
    randomize_in(0);
    reset=1;
    @(negedge clock); @(negedge clock);
    reset=0;
    // directed
    randomize_in(1); cycle_check;
    randomize_in(0); cycle_check;
    randomize_in(1); cycle_check;
    // link/regdst combos
    for (i=0;i<4;i=i+1) begin
      randomize_in(2); ID_Link=i[0]; ID_RegDst=i[1]; cycle_check;
    end
    // sign ext boundaries
    randomize_in(2); ID_SignExtImm=17'h0FFFF; cycle_check;
    randomize_in(2); ID_SignExtImm=17'h10000; cycle_check;
    // random
    for (i=0;i<300;i=i+1) begin
      randomize_in(2); cycle_check;
    end
    $display("PASS: [REQ_NORMAL_PASS_THROUGH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_ID_STALL_OR_FLUSH =====
module tb_REQ_ID_STALL_OR_FLUSH;
    reg __req_done = 1'b0;
  reg clock=0, reset=1, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link=0, ID_RegDst=0, ID_ALUSrcImm=0; reg [4:0] ID_ALUOp=0;
  reg ID_Movn=0, ID_Movz=0, ID_LLSC=0, ID_MemRead=0, ID_MemWrite=0, ID_MemByte=0, ID_MemHalf=0;
  reg ID_MemSignExtend=0, ID_Left=0, ID_Right=0, ID_RegWrite=0, ID_MemtoReg=0, ID_ReverseEndian=0;
  reg [4:0] ID_Rs=0, ID_Rt=0;
  reg ID_WantRsByEX=0, ID_NeedRsByEX=0, ID_WantRtByEX=0, ID_NeedRtByEX=0, ID_KernelMode=0;
  reg [31:0] ID_RestartPC=0; reg ID_IsBDS=0, ID_Trap=0, ID_TrapCond=0, ID_EX_CanErr=0, ID_M_CanErr=0;
  reg [31:0] ID_ReadData1=0, ID_ReadData2=0; reg [16:0] ID_SignExtImm=0;
  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite, EX_MemByte, EX_MemHalf;
  wire EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
  wire [1:0] EX_LinkRegDst; wire [4:0] EX_ALUOp, EX_Rs, EX_Rt, EX_Rd, EX_Shamt;
  wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX, EX_KernelMode;
  wire [31:0] EX_RestartPC, EX_ReadData1, EX_ReadData2, EX_SignExtImm;
  wire EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;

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

  always #5 clock=~clock;

  task fail(input [255:0] m);
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %0s", m); end
  endtask

  task drive(input [4:0] op, input mr, input mw, input rw);
    begin
      @(negedge clock);
      ID_ALUOp=op; ID_MemRead=mr; ID_MemWrite=mw; ID_RegWrite=rw;
      ID_Trap=1; ID_EX_CanErr=1; ID_M_CanErr=1;
      ID_WantRsByEX=1; ID_NeedRsByEX=1; ID_WantRtByEX=1; ID_NeedRtByEX=1;
      ID_Rs=5'h13; ID_Rt=5'h0A; ID_RestartPC=$random; ID_ReadData1=$random; ID_ReadData2=$random;
      ID_SignExtImm=$random;
    end
  endtask

  task check_cleared;
    begin
      #1;
      if (EX_ALUOp!==0) fail("ALUOp not cleared");
      if (EX_MemRead!==0) fail("MemRead not cleared");
      if (EX_MemWrite!==0) fail("MemWrite not cleared");
      if (EX_RegWrite!==0) fail("RegWrite not cleared");
      if (EX_Trap!==0) fail("Trap not cleared");
      if (EX_EX_CanErr!==0) fail("EX_CanErr not cleared");
      if (EX_M_CanErr!==0) fail("M_CanErr not cleared");
      if (EX_WantRsByEX!==0 || EX_NeedRsByEX!==0 || EX_WantRtByEX!==0 || EX_NeedRtByEX!==0)
        fail("register-usage not cleared");
      if (EX_RestartPC!==ID_RestartPC) fail("RestartPC not captured");
      if (EX_ReadData1!==ID_ReadData1) fail("ReadData1 not captured");
      if (EX_ReadData2!==ID_ReadData2) fail("ReadData2 not captured");
      if (EX_Rs!==ID_Rs || EX_Rt!==ID_Rt) fail("Rs/Rt not captured");
    end
  endtask

  task normal(input [4:0] op, input mr, input mw, input rw);
    begin
      drive(op,mr,mw,rw);
      @(posedge clock); #1;
      if (EX_ALUOp!==op || EX_MemRead!==mr || EX_MemWrite!==mw || EX_RegWrite!==rw)
        fail("normal capture mismatch");
      if (EX_Trap!==1 || EX_EX_CanErr!==1 || EX_M_CanErr!==1 || EX_WantRsByEX!==1 || EX_NeedRtByEX!==1)
        fail("normal capture of flags mismatch");
    end
  endtask

  task hazard(input st, input fl, input [4:0] op, input mr, input mw, input rw);
    begin
      drive(op,mr,mw,rw);
      ID_Stall=st; ID_Flush=fl;
      @(posedge clock); check_cleared;
      @(negedge clock); ID_Stall=0; ID_Flush=0;
    end
  endtask

  initial begin
    repeat(2) @(negedge clock);
    reset=0;
    normal(5'h1F,1,1,1);
    hazard(1,0,5'h1F,1,1,1);   // id_stall_active
    normal(5'h15,0,0,0);
    hazard(0,1,5'h1F,1,1,1);   // id_flush_active
    normal(5'h0A,0,0,0);
    hazard(1,0,5'h1A,0,0,0);   // stall_with_aluop
    normal(5'h01,0,0,0);
    hazard(0,1,5'h00,1,0,0);   // flush_with_memread
    normal(5'h01,0,0,0);
    hazard(1,0,5'h00,0,0,1);   // stall_with_register_write
    normal(5'h01,0,0,0);
    hazard(0,1,5'h00,0,1,0);   // flush_with_memory_write
    normal(5'h01,0,0,0);
    hazard(1,1,5'h1F,1,1,1);   // both
    normal(5'h07,1,1,1);
    $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SIGN_EXTEND_IMMEDIATE =====
module tb_REQ_SIGN_EXTEND_IMMEDIATE;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] imm=%h expected %h got %h", v, exp, sx); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_LINK_REG_DST =====
module tb_REQ_LINK_REG_DST;
    reg __req_done = 1'b0;
  reg clock = 0;
  reg reset = 1;
  reg ID_Flush = 0, ID_Stall = 0, EX_Stall = 0;
  reg ID_Link = 0, ID_RegDst = 0;
  wire [1:0] EX_LinkRegDst;
  wire EX_Link;

  IDEX_Stage dut(
    .clock(clock), .reset(reset), .ID_Flush(ID_Flush), .ID_Stall(ID_Stall), .EX_Stall(EX_Stall),
    .ID_Link(ID_Link), .ID_RegDst(ID_RegDst), .ID_ALUSrcImm(1'b0), .ID_ALUOp(5'd0),
    .ID_Movn(1'b0), .ID_Movz(1'b0), .ID_LLSC(1'b0), .ID_MemRead(1'b0), .ID_MemWrite(1'b0),
    .ID_MemByte(1'b0), .ID_MemHalf(1'b0), .ID_MemSignExtend(1'b0), .ID_Left(1'b0),
    .ID_Right(1'b0), .ID_RegWrite(1'b0), .ID_MemtoReg(1'b0), .ID_ReverseEndian(1'b0),
    .ID_Rs(5'd0), .ID_Rt(5'd0), .ID_WantRsByEX(1'b0), .ID_NeedRsByEX(1'b0),
    .ID_WantRtByEX(1'b0), .ID_NeedRtByEX(1'b0), .ID_KernelMode(1'b0),
    .ID_RestartPC(32'd0), .ID_IsBDS(1'b0), .ID_Trap(1'b0), .ID_TrapCond(1'b0),
    .ID_EX_CanErr(1'b0), .ID_M_CanErr(1'b0), .ID_ReadData1(32'd0), .ID_ReadData2(32'd0),
    .ID_SignExtImm(17'd0),
    .EX_Link(EX_Link), .EX_LinkRegDst(EX_LinkRegDst),
    .EX_ALUSrcImm(), .EX_ALUOp(), .EX_Movn(), .EX_Movz(), .EX_LLSC(), .EX_MemRead(),
    .EX_MemWrite(), .EX_MemByte(), .EX_MemHalf(), .EX_MemSignExtend(), .EX_Left(),
    .EX_Right(), .EX_RegWrite(), .EX_MemtoReg(), .EX_ReverseEndian(), .EX_Rs(), .EX_Rt(),
    .EX_WantRsByEX(), .EX_NeedRsByEX(), .EX_WantRtByEX(), .EX_NeedRtByEX(),
    .EX_KernelMode(), .EX_RestartPC(), .EX_IsBDS(), .EX_Trap(), .EX_TrapCond(),
    .EX_EX_CanErr(), .EX_M_CanErr(), .EX_ReadData1(), .EX_ReadData2(),
    .EX_SignExtImm(), .EX_Rd(), .EX_Shamt());

  always #5 clock = ~clock;

  reg [1:0] exp;
  integer i;

  task check(input [1:0] e, input [255:0] msg);
    begin
      if (EX_LinkRegDst !== e)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] %0s: got %b exp %b", msg, EX_LinkRegDst, e); end
    end
  endtask

  function [1:0] model(input l, input r);
    model = l ? 2'b10 : (r ? 2'b01 : 2'b00);
  endfunction

  // Apply inputs at negedge, capture at posedge, check, then flip inputs
  task load(input l, input r);
    begin
      @(negedge clock);
      ID_Link = l; ID_RegDst = r;
      @(posedge clock); #1;
      exp = model(l, r);
      check(exp, "load");
      @(negedge clock);
      ID_Link = ~l; ID_RegDst = ~r;
      #1;
      check(exp, "inputs changed w/o clock");
    end
  endtask

  initial begin
    repeat (2) @(negedge clock);
    reset = 0;
    load(0,0);
    load(0,1);
    load(1,0);
    load(1,1);
    load(0,1);
    load(0,0);
    load(1,1);
    for (i = 0; i < 4; i = i + 1) load(i[0], i[1]);

    // Stall hold: load rd state explicitly
    @(negedge clock);
    EX_Stall = 0; ID_Stall = 0; ID_Flush = 0;
    ID_Link = 0; ID_RegDst = 1;
    @(posedge clock); #1;
    check(2'b01, "rd state before stall");
    @(negedge clock);
    EX_Stall = 1; ID_Link = 1; ID_RegDst = 0;
    @(posedge clock); #1;
    check(2'b01, "EX_Stall hold");
    @(negedge clock);
    EX_Stall = 0;
    @(posedge clock); #1;
    check(2'b10, "after stall release link");
    @(negedge clock);
    ID_Link = 0; ID_RegDst = 0;
    @(posedge clock); #1;
    check(2'b00, "rt after link");
    $display("PASS: [REQ_LINK_REG_DST]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_EXTRACT_FIELDS =====
module tb_REQ_EXTRACT_FIELDS;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] SignExtImm low bits mismatch imm=%h got=%h", v, sei); end
      if (rd !== sei[15:11])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Rd mismatch imm=%h exp=%h got=%h", v, sei[15:11], rd); end
      if (sh !== sei[10:6])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Shamt mismatch imm=%h exp=%h got=%h", v, sei[10:6], sh); end
      if (rd !== v[15:11] || sh !== v[10:6])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] fields differ from input imm=%h rd=%h sh=%h", v, rd, sh); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module idex_stage_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_EX_STALL u_REQ_EX_STALL();
    tb_REQ_NORMAL_PASS_THROUGH u_REQ_NORMAL_PASS_THROUGH();
    tb_REQ_ID_STALL_OR_FLUSH u_REQ_ID_STALL_OR_FLUSH();
    tb_REQ_SIGN_EXTEND_IMMEDIATE u_REQ_SIGN_EXTEND_IMMEDIATE();
    tb_REQ_LINK_REG_DST u_REQ_LINK_REG_DST();
    tb_REQ_EXTRACT_FIELDS u_REQ_EXTRACT_FIELDS();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_EX_STALL.__req_done && u_REQ_NORMAL_PASS_THROUGH.__req_done && u_REQ_ID_STALL_OR_FLUSH.__req_done && u_REQ_SIGN_EXTEND_IMMEDIATE.__req_done && u_REQ_LINK_REG_DST.__req_done && u_REQ_EXTRACT_FIELDS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
