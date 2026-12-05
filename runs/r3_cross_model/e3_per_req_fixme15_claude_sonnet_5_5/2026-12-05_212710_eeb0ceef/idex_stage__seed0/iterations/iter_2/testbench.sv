`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  reg clock = 0;
  reg reset, ID_Flush, ID_Stall, EX_Stall;
  reg [127:0] dummy;
  reg ID_Link, ID_RegDst, ID_ALUSrcImm, ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite;
  reg ID_MemByte, ID_MemHalf, ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg;
  reg ID_ReverseEndian, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX;
  reg ID_KernelMode, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
  reg [4:0] ID_ALUOp, ID_Rs, ID_Rt;
  reg [31:0] ID_RestartPC, ID_ReadData1, ID_ReadData2;
  reg [16:0] ID_SignExtImm;

  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite;
  wire EX_MemByte, EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg;
  wire EX_ReverseEndian, EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX;
  wire EX_KernelMode, EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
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

  task drive_ones;
    begin
      ID_Link=1; ID_RegDst=1; ID_ALUSrcImm=1; ID_ALUOp=5'h1f; ID_Movn=1; ID_Movz=1; ID_LLSC=1;
      ID_MemRead=1; ID_MemWrite=1; ID_MemByte=1; ID_MemHalf=1; ID_MemSignExtend=1; ID_Left=1;
      ID_Right=1; ID_RegWrite=1; ID_MemtoReg=1; ID_ReverseEndian=1; ID_Rs=5'h1f; ID_Rt=5'h1f;
      ID_WantRsByEX=1; ID_NeedRsByEX=1; ID_WantRtByEX=1; ID_NeedRtByEX=1; ID_KernelMode=1;
      ID_RestartPC=32'hFFFFFFFF; ID_IsBDS=1; ID_Trap=1; ID_TrapCond=1; ID_EX_CanErr=1; ID_M_CanErr=1;
      ID_ReadData1=32'hA5A5A5A5; ID_ReadData2=32'h5A5A5A5A; ID_SignExtImm=17'h1FFFF;
    end
  endtask

  task chk_zero(input [255:0] name);
    reg [255:0] all;
    begin
      all = {EX_Link,EX_LinkRegDst,EX_ALUSrcImm,EX_ALUOp,EX_Movn,EX_Movz,EX_LLSC,EX_MemRead,EX_MemWrite,
        EX_MemByte,EX_MemHalf,EX_MemSignExtend,EX_Left,EX_Right,EX_RegWrite,EX_MemtoReg,EX_ReverseEndian,
        EX_Rs,EX_Rt,EX_WantRsByEX,EX_NeedRsByEX,EX_WantRtByEX,EX_NeedRtByEX,EX_KernelMode,EX_IsBDS,
        EX_Trap,EX_TrapCond,EX_EX_CanErr,EX_M_CanErr};
      if (all !== 0 || EX_RestartPC !== 0 || EX_ReadData1 !== 0 || EX_ReadData2 !== 0 ||
          EX_SignExtImm !== 0 || EX_Rd !== 0 || EX_Shamt !== 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] outputs not zero in scenario %0s", name); end
    end
  endtask

  task scen(input rs, input fl, input st, input exs, input [255:0] name);
    begin
      @(negedge clock);
      reset=0; ID_Flush=0; ID_Stall=0; EX_Stall=0;
      drive_ones;
      @(negedge clock);
      @(negedge clock);
      if (EX_ALUOp !== 5'h1f)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] pipeline did not load before reset (%0s)", name); end
      reset=rs; ID_Flush=fl; ID_Stall=st; EX_Stall=exs;
      @(negedge clock);
      #1 chk_zero(name);
      @(negedge clock);
      #1 chk_zero(name);
    end
  endtask

  initial begin
    reset=1; ID_Flush=0; ID_Stall=0; EX_Stall=0;
    drive_ones;
    @(negedge clock);
    @(negedge clock);
    #1 chk_zero("initial");
    scen(1,0,0,0,"reset_active");
    scen(1,0,1,0,"reset_idstall");
    scen(1,0,0,1,"reset_exstall");
    scen(1,1,0,0,"reset_flush");
    scen(1,1,1,1,"reset_all");
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_EX_STALL =====
module tb_REQ_EX_STALL;
    reg __req_done = 1'b0;
  reg clock=0, reset=0, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link=0, ID_RegDst=0, ID_ALUSrcImm=0;
  reg [4:0] ID_ALUOp=0;
  reg ID_Movn=0, ID_Movz=0, ID_LLSC=0, ID_MemRead=0, ID_MemWrite=0, ID_MemByte=0, ID_MemHalf=0;
  reg ID_MemSignExtend=0, ID_Left=0, ID_Right=0, ID_RegWrite=0, ID_MemtoReg=0, ID_ReverseEndian=0;
  reg [4:0] ID_Rs=0, ID_Rt=0;
  reg ID_WantRsByEX=0, ID_NeedRsByEX=0, ID_WantRtByEX=0, ID_NeedRtByEX=0, ID_KernelMode=0;
  reg [31:0] ID_RestartPC=0;
  reg ID_IsBDS=0, ID_Trap=0, ID_TrapCond=0, ID_EX_CanErr=0, ID_M_CanErr=0;
  reg [31:0] ID_ReadData1=0, ID_ReadData2=0;
  reg [16:0] ID_SignExtImm=0;
  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite, EX_MemByte, EX_MemHalf;
  wire EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
  wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX, EX_KernelMode;
  wire EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
  wire [1:0] EX_LinkRegDst;
  wire [4:0] EX_ALUOp, EX_Rs, EX_Rt, EX_Rd, EX_Shamt;
  wire [31:0] EX_RestartPC, EX_ReadData1, EX_ReadData2, EX_SignExtImm;

  IDEX_Stage dut(.*);

  always #5 clock=~clock;

  reg [255:0] snapv;
  function [255:0] snap(input dummy);
    snap = {EX_Link,EX_LinkRegDst,EX_ALUSrcImm,EX_ALUOp,EX_Movn,EX_Movz,EX_LLSC,EX_MemRead,
      EX_MemWrite,EX_MemByte,EX_MemHalf,EX_MemSignExtend,EX_Left,EX_Right,EX_RegWrite,
      EX_MemtoReg,EX_ReverseEndian,EX_Rs,EX_Rt,EX_WantRsByEX,EX_NeedRsByEX,EX_WantRtByEX,
      EX_NeedRtByEX,EX_KernelMode,EX_IsBDS,EX_Trap,EX_TrapCond,EX_EX_CanErr,EX_M_CanErr,
      EX_RestartPC[15:0],EX_ReadData1[15:0],EX_ReadData2[15:0],EX_SignExtImm[16:0]};
  endfunction

  // full wide check of data regs too
  reg [31:0] r_pc, r_d1, r_d2, r_imm;

  task setpat(input [31:0] s, input inv);
    begin
      ID_Link=s[0]^inv; ID_RegDst=s[1]^inv; ID_ALUSrcImm=s[2]^inv; ID_ALUOp=s[7:3]^{5{inv}};
      ID_Movn=s[8]^inv; ID_Movz=s[9]^inv; ID_LLSC=s[10]^inv; ID_MemRead=s[11]^inv;
      ID_MemWrite=s[12]^inv; ID_MemByte=s[13]^inv; ID_MemHalf=s[14]^inv;
      ID_MemSignExtend=s[15]^inv; ID_Left=s[16]^inv; ID_Right=s[17]^inv;
      ID_RegWrite=s[18]^inv; ID_MemtoReg=s[19]^inv; ID_ReverseEndian=s[20]^inv;
      ID_WantRsByEX=s[21]^inv; ID_NeedRsByEX=s[22]^inv; ID_WantRtByEX=s[23]^inv;
      ID_NeedRtByEX=s[24]^inv; ID_KernelMode=s[25]^inv; ID_IsBDS=s[26]^inv;
      ID_Trap=s[27]^inv; ID_TrapCond=s[28]^inv; ID_EX_CanErr=s[29]^inv; ID_M_CanErr=s[30]^inv;
      ID_Rs=s[4:0]^{5{inv}}; ID_Rt=s[9:5]^{5{inv}};
      ID_RestartPC=s^{32{inv}}^32'h1234_0000;
      ID_ReadData1=~s^{32{inv}}; ID_ReadData2=(s*3)^{32{inv}};
      ID_SignExtImm=s[16:0]^{17{inv}};
    end
  endtask

  task cyc(input fl, input ids, input exs);
    begin
      @(negedge clock);
      ID_Flush=fl; ID_Stall=ids; EX_Stall=exs;
    end
  endtask

  task chk(input [255:0] ref_s, input [31:0] pc, input [31:0] d1, input [31:0] d2, input [31:0] im, input [127:0] nm);
    begin
      if (snap(0)!==ref_s || EX_RestartPC!==pc || EX_ReadData1!==d1 || EX_ReadData2!==d2 || EX_SignExtImm!==im)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] state changed during stall (%0s)", nm); end
    end
  endtask

  task stall_case(input fl, input ids, input [127:0] nm);
    integer i;
    begin
      // load known instruction
      @(negedge clock); reset=0; EX_Stall=0; ID_Flush=0; ID_Stall=0;
      setpat(32'h2A5C_3E96, 0);
      @(negedge clock);
      snapv=snap(0); r_pc=EX_RestartPC; r_d1=EX_ReadData1; r_d2=EX_ReadData2; r_imm=EX_SignExtImm;
      if (EX_RestartPC!==(32'h2A5C_3E96^32'h1234_0000)) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] initial load failed"); end
      // stall with changing inputs
      for (i=0;i<3;i=i+1) begin
        setpat(32'h55AA_1234+i*7, i%2);
        ID_Flush=fl; ID_Stall=ids; EX_Stall=1;
        @(posedge clock); #1;
        chk(snapv,r_pc,r_d1,r_d2,r_imm,nm);
        @(negedge clock);
      end
      // release: new inputs captured
      setpat(32'h1357_9BDF, 0);
      ID_Flush=0; ID_Stall=0; EX_Stall=0;
      @(posedge clock); #1;
      if (EX_RestartPC!==(32'h1357_9BDF^32'h1234_0000) || EX_ReadData1!==~32'h1357_9BDF)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EX_STALL] not updated after stall release (%0s)", nm); end
    end
  endtask

  initial begin
    reset=1; @(negedge clock); @(negedge clock); reset=0;
    stall_case(0,0,"ex_stall_active");
    stall_case(0,1,"ex_stall_with_id_stall");
    stall_case(1,0,"ex_stall_with_flush");
    stall_case(1,1,"stall_flush_idstall");
    $display("PASS: [REQ_EX_STALL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_NORMAL_PASS_THROUGH =====
module tb_REQ_NORMAL_PASS_THROUGH;
    reg __req_done = 1'b0;
  reg clock=0, reset=0, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link, ID_RegDst, ID_ALUSrcImm; reg [4:0] ID_ALUOp;
  reg ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf, ID_MemSignExtend;
  reg ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
  reg [4:0] ID_Rs, ID_Rt;
  reg ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX, ID_KernelMode;
  reg [31:0] ID_RestartPC;
  reg ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
  reg [31:0] ID_ReadData1, ID_ReadData2; reg [16:0] ID_SignExtImm;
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

  always #5 clock = ~clock;

  reg [31:0] se; reg [1:0] elrd;
  integer i;

  task chk(input [31:0] a, input [31:0] b, input [255:0] n);
    if (a !== b) begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %0s got %h exp %h", n, a, b); end
  endtask

  task drive(input [255:0] mode);
    begin
      if (mode == 0) begin
        ID_Link=0;ID_RegDst=0;ID_ALUSrcImm=0;ID_ALUOp=0;ID_Movn=0;ID_Movz=0;ID_LLSC=0;ID_MemRead=0;
        ID_MemWrite=0;ID_MemByte=0;ID_MemHalf=0;ID_MemSignExtend=0;ID_Left=0;ID_Right=0;ID_RegWrite=0;
        ID_MemtoReg=0;ID_ReverseEndian=0;ID_Rs=0;ID_Rt=0;ID_WantRsByEX=0;ID_NeedRsByEX=0;ID_WantRtByEX=0;
        ID_NeedRtByEX=0;ID_KernelMode=0;ID_RestartPC=0;ID_IsBDS=0;ID_Trap=0;ID_TrapCond=0;ID_EX_CanErr=0;
        ID_M_CanErr=0;ID_ReadData1=0;ID_ReadData2=0;ID_SignExtImm=0;
      end else if (mode == 1) begin
        ID_Link=1;ID_RegDst=1;ID_ALUSrcImm=1;ID_ALUOp=5'h1f;ID_Movn=1;ID_Movz=1;ID_LLSC=1;ID_MemRead=1;
        ID_MemWrite=1;ID_MemByte=1;ID_MemHalf=1;ID_MemSignExtend=1;ID_Left=1;ID_Right=1;ID_RegWrite=1;
        ID_MemtoReg=1;ID_ReverseEndian=1;ID_Rs=5'h1f;ID_Rt=5'h1f;ID_WantRsByEX=1;ID_NeedRsByEX=1;ID_WantRtByEX=1;
        ID_NeedRtByEX=1;ID_KernelMode=1;ID_RestartPC=32'hffffffff;ID_IsBDS=1;ID_Trap=1;ID_TrapCond=1;ID_EX_CanErr=1;
        ID_M_CanErr=1;ID_ReadData1=32'hffffffff;ID_ReadData2=32'hffffffff;ID_SignExtImm=17'h1ffff;
      end else begin
        ID_Link=$random;ID_RegDst=$random;ID_ALUSrcImm=$random;ID_ALUOp=$random;ID_Movn=$random;ID_Movz=$random;
        ID_LLSC=$random;ID_MemRead=$random;ID_MemWrite=$random;ID_MemByte=$random;ID_MemHalf=$random;
        ID_MemSignExtend=$random;ID_Left=$random;ID_Right=$random;ID_RegWrite=$random;ID_MemtoReg=$random;
        ID_ReverseEndian=$random;ID_Rs=$random;ID_Rt=$random;ID_WantRsByEX=$random;ID_NeedRsByEX=$random;
        ID_WantRtByEX=$random;ID_NeedRtByEX=$random;ID_KernelMode=$random;ID_RestartPC=$random;ID_IsBDS=$random;
        ID_Trap=$random;ID_TrapCond=$random;ID_EX_CanErr=$random;ID_M_CanErr=$random;ID_ReadData1=$random;
        ID_ReadData2=$random;ID_SignExtImm=$random;
      end
    end
  endtask

  task step(input [255:0] mode);
    begin
      @(negedge clock);
      drive(mode);
      @(negedge clock);
      se = {{15{ID_SignExtImm[16]}}, ID_SignExtImm};
      elrd = ID_Link ? 2'b10 : (ID_RegDst ? 2'b01 : 2'b00);
      chk(EX_Link,ID_Link,"Link"); chk(EX_LinkRegDst,elrd,"LinkRegDst");
      chk(EX_ALUSrcImm,ID_ALUSrcImm,"ALUSrcImm"); chk(EX_ALUOp,ID_ALUOp,"ALUOp");
      chk(EX_Movn,ID_Movn,"Movn"); chk(EX_Movz,ID_Movz,"Movz"); chk(EX_LLSC,ID_LLSC,"LLSC");
      chk(EX_MemRead,ID_MemRead,"MemRead"); chk(EX_MemWrite,ID_MemWrite,"MemWrite");
      chk(EX_MemByte,ID_MemByte,"MemByte"); chk(EX_MemHalf,ID_MemHalf,"MemHalf");
      chk(EX_MemSignExtend,ID_MemSignExtend,"MemSignExtend"); chk(EX_Left,ID_Left,"Left");
      chk(EX_Right,ID_Right,"Right"); chk(EX_RegWrite,ID_RegWrite,"RegWrite");
      chk(EX_MemtoReg,ID_MemtoReg,"MemtoReg"); chk(EX_ReverseEndian,ID_ReverseEndian,"ReverseEndian");
      chk(EX_Rs,ID_Rs,"Rs"); chk(EX_Rt,ID_Rt,"Rt");
      chk(EX_WantRsByEX,ID_WantRsByEX,"WantRs"); chk(EX_NeedRsByEX,ID_NeedRsByEX,"NeedRs");
      chk(EX_WantRtByEX,ID_WantRtByEX,"WantRt"); chk(EX_NeedRtByEX,ID_NeedRtByEX,"NeedRt");
      chk(EX_KernelMode,ID_KernelMode,"KernelMode"); chk(EX_RestartPC,ID_RestartPC,"RestartPC");
      chk(EX_IsBDS,ID_IsBDS,"IsBDS"); chk(EX_Trap,ID_Trap,"Trap"); chk(EX_TrapCond,ID_TrapCond,"TrapCond");
      chk(EX_EX_CanErr,ID_EX_CanErr,"EX_CanErr"); chk(EX_M_CanErr,ID_M_CanErr,"M_CanErr");
      chk(EX_ReadData1,ID_ReadData1,"ReadData1"); chk(EX_ReadData2,ID_ReadData2,"ReadData2");
      chk(EX_SignExtImm,se,"SignExtImm");
      chk(EX_Rd,se[15:11],"Rd"); chk(EX_Shamt,se[10:6],"Shamt");
    end
  endtask

  initial begin
    drive(0);
    reset = 1;
    repeat (3) @(negedge clock);
    reset = 0;
    step(0);
    step(1);
    step(0);
    for (i=0;i<200;i=i+1) step(2);
    $display("PASS: [REQ_NORMAL_PASS_THROUGH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_ID_STALL_OR_FLUSH =====
module tb_REQ_ID_STALL_OR_FLUSH;
    reg __req_done = 1'b0;
  reg clock = 0, reset = 0, ID_Flush = 0, ID_Stall = 0, EX_Stall = 0;
  reg ID_Link, ID_RegDst, ID_ALUSrcImm, ID_Movn, ID_Movz, ID_LLSC, ID_MemRead, ID_MemWrite;
  reg ID_MemByte, ID_MemHalf, ID_MemSignExtend, ID_Left, ID_Right, ID_RegWrite, ID_MemtoReg;
  reg ID_ReverseEndian, ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX;
  reg ID_KernelMode, ID_IsBDS, ID_Trap, ID_TrapCond, ID_EX_CanErr, ID_M_CanErr;
  reg [4:0] ID_ALUOp, ID_Rs, ID_Rt;
  reg [31:0] ID_RestartPC, ID_ReadData1, ID_ReadData2;
  reg [16:0] ID_SignExtImm;
  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite, EX_MemByte;
  wire EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
  wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX, EX_KernelMode, EX_IsBDS;
  wire EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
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

  reg [255:0] scen;

  task fail(input [255:0] m);
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] %0s: %0s", scen, m); end
  endtask

  // mode: 0 all ones, 1 only MemRead, 2 only MemWrite, 3 only RegWrite, 4 only ALUOp
  task drive(input integer mode);
    reg a;
    begin
      a = (mode == 0);
      ID_Link=1; ID_RegDst=1; ID_ALUSrcImm=1; ID_Movn=1; ID_Movz=1; ID_LLSC=1;
      ID_MemByte=1; ID_MemHalf=1; ID_MemSignExtend=1; ID_Left=1; ID_Right=1;
      ID_MemtoReg=1; ID_ReverseEndian=1; ID_Rs=5'h15; ID_Rt=5'h0A; ID_KernelMode=1;
      ID_RestartPC=32'hDEADBEE0; ID_IsBDS=1; ID_TrapCond=1;
      ID_ReadData1=32'h12345678; ID_ReadData2=32'h9ABCDEF0; ID_SignExtImm=17'h0ABCD;
      ID_ALUOp   = (a || mode==4) ? 5'h1F : 5'h00;
      ID_MemRead = (a || mode==1);
      ID_MemWrite= (a || mode==2);
      ID_RegWrite= (a || mode==3);
      ID_Trap=a; ID_EX_CanErr=a; ID_M_CanErr=a;
      ID_WantRsByEX=a; ID_NeedRsByEX=a; ID_WantRtByEX=a; ID_NeedRtByEX=a;
    end
  endtask

  task check_cleared;
    begin
      if (EX_ALUOp!==5'h0) fail("ALUOp not cleared");
      if (EX_MemRead!==1'b0) fail("MemRead not cleared");
      if (EX_MemWrite!==1'b0) fail("MemWrite not cleared");
      if (EX_RegWrite!==1'b0) fail("RegWrite not cleared");
      if (EX_Trap!==1'b0) fail("Trap not cleared");
      if (EX_EX_CanErr!==1'b0) fail("EX_CanErr not cleared");
      if (EX_M_CanErr!==1'b0) fail("M_CanErr not cleared");
      if (EX_WantRsByEX!==1'b0) fail("WantRs not cleared");
      if (EX_NeedRsByEX!==1'b0) fail("NeedRs not cleared");
      if (EX_WantRtByEX!==1'b0) fail("WantRt not cleared");
      if (EX_NeedRtByEX!==1'b0) fail("NeedRt not cleared");
    end
  endtask

  task check_captured;
    begin
      if (EX_RestartPC!==32'hDEADBEE0) fail("RestartPC not captured");
      if (EX_ReadData1!==32'h12345678) fail("ReadData1 not captured");
      if (EX_ReadData2!==32'h9ABCDEF0) fail("ReadData2 not captured");
      if (EX_Rs!==5'h15) fail("Rs not captured");
      if (EX_Rt!==5'h0A) fail("Rt not captured");
      if (EX_Link!==1'b1) fail("Link not captured");
      if (EX_ALUSrcImm!==1'b1) fail("ALUSrcImm not captured");
      if (EX_KernelMode!==1'b1) fail("KernelMode not captured");
      if (EX_IsBDS!==1'b1) fail("IsBDS not captured");
      if (EX_TrapCond!==1'b1) fail("TrapCond not captured");
    end
  endtask

  // Normal capture: all-ones stimulus fully propagates
  task check_normal;
    begin
      if (EX_ALUOp!==5'h1F) fail("normal ALUOp");
      if (EX_MemRead!==1'b1) fail("normal MemRead");
      if (EX_MemWrite!==1'b1) fail("normal MemWrite");
      if (EX_RegWrite!==1'b1) fail("normal RegWrite");
      if (EX_MemtoReg!==1'b1) fail("normal MemtoReg");
      if (EX_Trap!==1'b1) fail("normal Trap");
      if (EX_EX_CanErr!==1'b1 || EX_M_CanErr!==1'b1) fail("normal CanErr");
      if (EX_WantRsByEX!==1'b1 || EX_NeedRsByEX!==1'b1 ||
          EX_WantRtByEX!==1'b1 || EX_NeedRtByEX!==1'b1) fail("normal reg usage");
      if (EX_Movn!==1'b1 || EX_Movz!==1'b1 || EX_LLSC!==1'b1) fail("normal Mov/LLSC");
      if (EX_MemByte!==1'b1 || EX_MemHalf!==1'b1 || EX_MemSignExtend!==1'b1) fail("normal mem attrs");
      if (EX_Left!==1'b1 || EX_Right!==1'b1 || EX_ReverseEndian!==1'b1) fail("normal Left/Right/Rev");
      check_captured;
    end
  endtask

  task run(input st, input fl, input integer mode, input [255:0] n);
    begin
      scen = n;
      @(negedge clock);
      reset=0; EX_Stall=0; ID_Stall=0; ID_Flush=0;
      drive(0);
      @(negedge clock);
      check_normal;
      drive(mode);
      ID_Stall=st; ID_Flush=fl;
      @(negedge clock);
      check_cleared;
      check_captured;
      drive(0);
      ID_Stall=0; ID_Flush=0;
      @(negedge clock);
      check_normal;
    end
  endtask

  initial begin
    scen = "init";
    drive(0);
    reset=1;
    @(negedge clock); @(negedge clock);
    reset=0;
    run(1,0,0,"id_stall_active");
    run(0,1,0,"id_flush_active");
    run(1,0,4,"id_stall_with_aluop");
    run(0,1,1,"id_flush_with_memread");
    run(1,0,3,"stall_with_register_write");
    run(0,1,2,"flush_with_memory_write");
    run(1,1,0,"stall_and_flush");
    $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SIGN_EXTEND_IMMEDIATE =====
module tb_REQ_SIGN_EXTEND_IMMEDIATE;
    reg __req_done = 1'b0;
  reg clock = 0;
  reg reset = 1;
  reg [16:0] imm = 0;
  wire [31:0] ext;
  wire [1:0] lrd;
  wire [4:0] rd, sh;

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
    .EX_M_CanErr(), .EX_ReadData1(), .EX_ReadData2(), .EX_SignExtImm(ext),
    .EX_Rd(rd), .EX_Shamt(sh));

  always #5 clock = ~clock;

  task apply(input [16:0] v);
    reg [31:0] exp;
    begin
      @(negedge clock);
      imm = v;
      @(negedge clock);
      exp = {{15{v[16]}}, v};
      if (ext !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] imm=%h got=%h exp=%h", v, ext, exp); end
    end
  endtask

  integer i;
  initial begin
    repeat (2) @(negedge clock);
    reset = 0;
    apply(17'h00000);
    apply(17'h00001);
    apply(17'h0ABCD);
    apply(17'h0FFFF);
    apply(17'h10000);
    apply(17'h1FFFF);
    apply(17'h12345);
    apply(17'h00000);
    for (i = 0; i < 200; i = i + 1) apply($random);
    $display("PASS: [REQ_SIGN_EXTEND_IMMEDIATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_LINK_REG_DST =====
module tb_REQ_LINK_REG_DST;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] %0s EX_Link expected %b got %b", name, l, EX_Link); end
      if (EX_LinkRegDst !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] %0s expected %b got %b", name, exp, EX_LinkRegDst); end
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
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_LINK_REG_DST] output changed during EX_Stall"); end
    EX_Stall = 0;

    // Normal operation resumes after stall
    step(1, 0); chk(1, 0, "link after stall");
    step(0, 0); chk(0, 0, "rt after link");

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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] SignExtImm %h exp %h", ex_imm, exp); end
      if (ex_rd !== ex_imm[15:11])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] Rd %h imm %h", ex_rd, ex_imm); end
      if (ex_shamt !== ex_imm[10:6])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] Shamt %h imm %h", ex_shamt, ex_imm); end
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
