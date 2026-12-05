module tb;
  reg clock=0, reset=1;
  reg ID_Flush=0, ID_Stall=0, EX_Stall=0;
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
  wire [1:0] EX_LinkRegDst;
  wire [4:0] EX_ALUOp, EX_Rs, EX_Rt, EX_Rd, EX_Shamt;
  wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX, EX_KernelMode;
  wire [31:0] EX_RestartPC, EX_ReadData1, EX_ReadData2, EX_SignExtImm;
  wire EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;

  IDEX_Stage d(.clock(clock),.reset(reset),.ID_Flush(ID_Flush),.ID_Stall(ID_Stall),.EX_Stall(EX_Stall),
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

  task fail(input [255:0] m); begin $fatal(1,"FAIL: %0s",m); end endtask

  // Hazard-critical signals that must be cleared by bubble (stall/flush/reset)
  task chk_bubble(input [255:0] m);
    begin
      if (EX_RegWrite!==1'b0 || EX_MemRead!==1'b0 || EX_MemWrite!==1'b0 ||
          EX_Trap!==1'b0 || EX_EX_CanErr!==1'b0 || EX_M_CanErr!==1'b0)
        fail(m);
    end
  endtask

  // Reset clears everything control-related
  task chk_reset_zero(input [255:0] m);
    begin
      chk_bubble(m);
      if (EX_Link!==1'b0 || EX_Movn!==1'b0 || EX_Movz!==1'b0 || EX_LLSC!==1'b0) fail(m);
    end
  endtask

  task rnd;
    begin
      ID_Link=$random; ID_RegDst=$random; ID_ALUSrcImm=$random; ID_ALUOp=$random;
      ID_Movn=$random; ID_Movz=$random; ID_LLSC=$random; ID_MemRead=$random; ID_MemWrite=$random;
      ID_MemByte=$random; ID_MemHalf=$random; ID_MemSignExtend=$random; ID_Left=$random;
      ID_Right=$random; ID_RegWrite=$random; ID_MemtoReg=$random; ID_ReverseEndian=$random;
      ID_Rs=$random; ID_Rt=$random; ID_WantRsByEX=$random; ID_NeedRsByEX=$random;
      ID_WantRtByEX=$random; ID_NeedRtByEX=$random; ID_KernelMode=$random;
      ID_RestartPC=$random; ID_IsBDS=$random; ID_Trap=$random; ID_TrapCond=$random;
      ID_EX_CanErr=$random; ID_M_CanErr=$random; ID_ReadData1=$random; ID_ReadData2=$random;
      ID_SignExtImm=$random;
    end
  endtask

  // Derived outputs are combinational on registered state; check vs expected from stored inputs
  task chk_mirror;
    reg [31:0] se; reg [1:0] lrd;
    begin
      se = {{15{ID_SignExtImm[16]}},ID_SignExtImm};
      lrd = ID_Link ? 2'b10 : (ID_RegDst ? 2'b01 : 2'b00);
      if (EX_Link!==ID_Link || EX_ALUSrcImm!==ID_ALUSrcImm || EX_ALUOp!==ID_ALUOp) fail("link/alu");
      if (EX_Movn!==ID_Movn || EX_Movz!==ID_Movz || EX_LLSC!==ID_LLSC) fail("mov/llsc");
      if (EX_MemRead!==ID_MemRead || EX_MemWrite!==ID_MemWrite || EX_MemByte!==ID_MemByte) fail("mem");
      if (EX_MemHalf!==ID_MemHalf || EX_MemSignExtend!==ID_MemSignExtend) fail("memh");
      if (EX_Left!==ID_Left || EX_Right!==ID_Right || EX_RegWrite!==ID_RegWrite) fail("lr/rw");
      if (EX_MemtoReg!==ID_MemtoReg || EX_ReverseEndian!==ID_ReverseEndian) fail("m2r/re");
      if (EX_Rs!==ID_Rs || EX_Rt!==ID_Rt) fail("rs/rt");
      if (EX_WantRsByEX!==ID_WantRsByEX || EX_NeedRsByEX!==ID_NeedRsByEX) fail("rs want");
      if (EX_WantRtByEX!==ID_WantRtByEX || EX_NeedRtByEX!==ID_NeedRtByEX) fail("rt want");
      if (EX_KernelMode!==ID_KernelMode || EX_RestartPC!==ID_RestartPC || EX_IsBDS!==ID_IsBDS) fail("km/pc/bds");
      if (EX_Trap!==ID_Trap || EX_TrapCond!==ID_TrapCond) fail("trap");
      if (EX_EX_CanErr!==ID_EX_CanErr || EX_M_CanErr!==ID_M_CanErr) fail("canerr");
      if (EX_ReadData1!==ID_ReadData1 || EX_ReadData2!==ID_ReadData2) fail("rdata");
      if (EX_SignExtImm!==se) fail("signext");
      if (EX_Rd!==se[15:11] || EX_Shamt!==se[10:6]) fail("rd/shamt");
      if (EX_LinkRegDst!==lrd) fail("linkregdst");
    end
  endtask

  task step; begin @(posedge clock); #1; end endtask

  integer i;
  reg [31:0] sPC, sD1;
  reg [4:0] sRs;
  reg [1:0] sLrd;
  initial begin
    reset=1; step; step;
    chk_reset_zero("reset ctrl");
    @(negedge clock); reset=0;
    for (i=0;i<40;i=i+1) begin
      rnd;
      if (i==0) ID_SignExtImm=17'h1FFFF;
      if (i==1) ID_SignExtImm=17'h0ABCD;
      if (i==2) ID_SignExtImm=17'h10000;
      step; chk_mirror;
      @(negedge clock);
    end
    // load known instruction
    rnd; ID_RegWrite=1; ID_Link=0; step; chk_mirror;
    sPC=EX_RestartPC; sD1=EX_ReadData1; sRs=EX_Rs;
    // EX_Stall holds
    @(negedge clock); rnd; EX_Stall=1; step;
    if (EX_RestartPC!==sPC || EX_ReadData1!==sD1 || EX_Rs!==sRs || EX_RegWrite!==1'b1) fail("EX_Stall hold");
    // EX_Stall priority over flush/stall
    @(negedge clock); rnd; ID_Flush=1; ID_Stall=1; step;
    if (EX_RestartPC!==sPC || EX_ReadData1!==sD1 || EX_RegWrite!==1'b1) fail("EX_Stall priority");
    @(negedge clock); ID_Flush=0; ID_Stall=0; EX_Stall=0;
    // ID_Stall bubble
    rnd; ID_RegWrite=1; ID_MemWrite=1; ID_Trap=1; ID_EX_CanErr=1; ID_M_CanErr=1; ID_MemRead=1; ID_Stall=1; step;
    chk_bubble("ID_Stall bubble");
    @(negedge clock); ID_Stall=0;
    // flush bubble
    rnd; ID_RegWrite=1; ID_MemRead=1; ID_MemWrite=1; ID_Trap=1; ID_EX_CanErr=1; ID_M_CanErr=1; ID_Link=1; ID_Flush=1; step;
    chk_bubble("flush bubble");
    @(negedge clock); ID_Flush=0;
    // resume
    rnd; step; chk_mirror;
    // reset mid-run
    @(negedge clock); rnd; ID_RegWrite=1; ID_MemRead=1; ID_Link=1; ID_Trap=1; reset=1; step;
    chk_reset_zero("reset mid");
    @(negedge clock); reset=0;
    rnd; step; chk_mirror;
    // LinkRegDst: uses registered Link/RegDst
    @(negedge clock); rnd; ID_Link=1; ID_RegDst=1; step;
    if (EX_LinkRegDst!==2'b10) fail("lrd link");
    @(negedge clock); ID_Link=0; ID_RegDst=1; step;
    if (EX_LinkRegDst!==2'b01) fail("lrd rd");
    @(negedge clock); ID_Link=0; ID_RegDst=0; step;
    if (EX_LinkRegDst!==2'b00) fail("lrd rt");
    @(negedge clock); ID_Link=1; ID_RegDst=0; step;
    if (EX_LinkRegDst!==2'b10) fail("lrd link rt");
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
