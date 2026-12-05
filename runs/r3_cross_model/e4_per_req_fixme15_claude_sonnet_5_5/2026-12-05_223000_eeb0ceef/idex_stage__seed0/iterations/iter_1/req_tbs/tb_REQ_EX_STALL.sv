module tb_REQ_EX_STALL;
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
        $fatal(1, "FAIL: [REQ_EX_STALL] X/Z on outputs after load %0d", k);
      if (EX_RestartPC !== exp_pc || EX_ReadData1 !== exp_rd1 || EX_ReadData2 !== exp_rd2 ||
          EX_Rs !== exp_rs || EX_Rt !== exp_rt)
        $fatal(1, "FAIL: [REQ_EX_STALL] load %0d did not take effect", k);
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
          $fatal(1, "FAIL: [REQ_EX_STALL] outputs changed during EX_Stall (id_stall=%0d flush=%0d cycle=%0d)", s, f, i);
        if (EX_RestartPC !== exp_pc || EX_ReadData1 !== exp_rd1 || EX_ReadData2 !== exp_rd2 ||
            EX_Rs !== exp_rs || EX_Rt !== exp_rt)
          $fatal(1, "FAIL: [REQ_EX_STALL] held values differ from loaded instruction (id_stall=%0d flush=%0d)", s, f);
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
      $fatal(1, "FAIL: [REQ_EX_STALL] pipeline did not advance after stall release");
    stall(0,0,6);   // stall_with_changed_operand
    load(7);
    if (EX_ReadData1 !== 32'h1234567F)
      $fatal(1, "FAIL: [REQ_EX_STALL] no advance after second stall");
    stall(0,1,8);
    load(9);
    if (EX_ReadData1 !== 32'h12345681)
      $fatal(1, "FAIL: [REQ_EX_STALL] no advance after flush+stall");
    $display("PASS: [REQ_EX_STALL]");
    $finish;
  end
endmodule
