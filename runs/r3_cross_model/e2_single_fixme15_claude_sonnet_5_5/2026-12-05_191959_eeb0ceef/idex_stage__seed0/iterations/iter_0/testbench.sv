module tb;
  reg clock=0, reset=0, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link=0, ID_RegDst=0, ID_ALUSrcImm=0; reg [4:0] ID_ALUOp=0;
  reg ID_Movn=0, ID_Movz=0, ID_LLSC=0, ID_MemRead=0, ID_MemWrite=0, ID_MemByte=0, ID_MemHalf=0, ID_MemSignExtend=0, ID_Left=0, ID_Right=0, ID_RegWrite=0, ID_MemtoReg=0, ID_ReverseEndian=0;
  reg [4:0] ID_Rs=0, ID_Rt=0;
  reg ID_WantRsByEX=0, ID_NeedRsByEX=0, ID_WantRtByEX=0, ID_NeedRtByEX=0, ID_KernelMode=0;
  reg [31:0] ID_RestartPC=0, ID_ReadData1=0, ID_ReadData2=0;
  reg ID_IsBDS=0, ID_Trap=0, ID_TrapCond=0, ID_EX_CanErr=0, ID_M_CanErr=0;
  reg [16:0] ID_SignExtImm=0;
  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite, EX_MemByte, EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
  wire [1:0] EX_LinkRegDst; wire [4:0] EX_ALUOp, EX_Rs, EX_Rt, EX_Rd, EX_Shamt;
  wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX, EX_KernelMode, EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
  wire [31:0] EX_RestartPC, EX_ReadData1, EX_ReadData2, EX_SignExtImm;

  IDEX_Stage d(.*);
  always #5 clock=~clock;

  // expected state
  reg e_link=0,e_rd=0,e_alusrc=0; reg [4:0] e_op=0,e_rs=0,e_rt=0;
  reg e_mr=0,e_mw=0,e_rw=0,e_m2r=0,e_trap=0,e_ex=0,e_m=0,e_wrs=0,e_nrs=0,e_wrt=0,e_nrt=0,e_km=0,e_bds=0,e_tc=0;
  reg e_movn=0,e_movz=0,e_llsc=0;
  reg [31:0] e_pc=0,e_d1=0,e_d2=0; reg [16:0] e_imm=0;
  reg [31:0] ext; reg [1:0] elrd;
  integer i;

  task chk(input [255:0] tag);
    begin
      ext = {{15{e_imm[16]}},e_imm};
      elrd = e_link ? 2'b10 : (e_rd ? 2'b01 : 2'b00);
      if (EX_ALUOp!==e_op) $fatal(1,"FAIL: [%0s] ALUOp",tag);
      if (EX_MemRead!==e_mr || EX_MemWrite!==e_mw) $fatal(1,"FAIL: [%0s] Mem",tag);
      if (EX_RegWrite!==e_rw || EX_MemtoReg!==e_m2r) $fatal(1,"FAIL: [%0s] RegWrite",tag);
      if (EX_Trap!==e_trap || EX_EX_CanErr!==e_ex || EX_M_CanErr!==e_m) $fatal(1,"FAIL: [%0s] Trap/Err",tag);
      if (EX_WantRsByEX!==e_wrs || EX_NeedRsByEX!==e_nrs || EX_WantRtByEX!==e_wrt || EX_NeedRtByEX!==e_nrt) $fatal(1,"FAIL: [%0s] Want/Need",tag);
      if (EX_Rs!==e_rs || EX_Rt!==e_rt || EX_RestartPC!==e_pc) $fatal(1,"FAIL: [%0s] Rs/Rt/PC",tag);
      if (EX_ReadData1!==e_d1 || EX_ReadData2!==e_d2) $fatal(1,"FAIL: [%0s] Data",tag);
      if (EX_KernelMode!==e_km || EX_IsBDS!==e_bds || EX_TrapCond!==e_tc) $fatal(1,"FAIL: [%0s] KM/BDS/TC",tag);
      if (EX_SignExtImm!==ext) $fatal(1,"FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] %0s imm",tag);
      if (EX_Rd!==ext[15:11] || EX_Shamt!==ext[10:6]) $fatal(1,"FAIL: [REQ_EXTRACT_FIELDS] %0s",tag);
    end
  endtask

  task step(input [255:0] tag, input chklink);
    begin
      @(negedge clock);
      if (reset) begin
        e_link=0;e_rd=0;e_alusrc=0;e_op=0;e_rs=0;e_rt=0;e_mr=0;e_mw=0;e_rw=0;e_m2r=0;e_trap=0;e_ex=0;e_m=0;
        e_wrs=0;e_nrs=0;e_wrt=0;e_nrt=0;e_km=0;e_bds=0;e_tc=0;e_pc=0;e_d1=0;e_d2=0;e_imm=0;
      end else if (!EX_Stall) begin
        e_rs=ID_Rs;e_rt=ID_Rt;e_km=ID_KernelMode;e_pc=ID_RestartPC;e_bds=ID_IsBDS;e_tc=ID_TrapCond;
        e_d1=ID_ReadData1;e_d2=ID_ReadData2;e_imm=ID_SignExtImm;e_rd=ID_RegDst;e_link=ID_Link;
        if (ID_Stall||ID_Flush) begin
          e_op=0;e_mr=0;e_mw=0;e_rw=0;e_m2r=0;e_trap=0;e_ex=0;e_m=0;e_wrs=0;e_nrs=0;e_wrt=0;e_nrt=0;
        end else begin
          e_op=ID_ALUOp;e_mr=ID_MemRead;e_mw=ID_MemWrite;e_rw=ID_RegWrite;e_m2r=ID_MemtoReg;e_trap=ID_Trap;
          e_ex=ID_EX_CanErr;e_m=ID_M_CanErr;e_wrs=ID_WantRsByEX;e_nrs=ID_NeedRsByEX;e_wrt=ID_WantRtByEX;e_nrt=ID_NeedRtByEX;
        end
      end
      @(posedge clock); #1;
      chk(tag);
      if (chklink && !(reset||ID_Stall||ID_Flush) ) begin
        if (EX_LinkRegDst!==elrd) $fatal(1,"FAIL: [REQ_LINK_REG_DST] %0s",tag);
        if (EX_Link!==e_link) $fatal(1,"FAIL: [REQ_NORMAL_PASS_THROUGH] link");
      end
    end
  endtask

  task rnd;
    begin
      ID_Link=$random;ID_RegDst=$random;ID_ALUOp=$random;ID_MemRead=$random;ID_MemWrite=$random;
      ID_RegWrite=$random;ID_MemtoReg=$random;ID_Rs=$random;ID_Rt=$random;ID_WantRsByEX=$random;
      ID_NeedRsByEX=$random;ID_WantRtByEX=$random;ID_NeedRtByEX=$random;ID_KernelMode=$random;
      ID_RestartPC=$random;ID_IsBDS=$random;ID_Trap=$random;ID_TrapCond=$random;ID_EX_CanErr=$random;
      ID_M_CanErr=$random;ID_ReadData1=$random;ID_ReadData2=$random;ID_SignExtImm=$random;
    end
  endtask

  initial begin
    reset=1; rnd; step("[REQ_RESET] reset",0);
    reset=1; EX_Stall=1; ID_Flush=1; rnd; step("[REQ_RESET] reset stall flush",0);
    reset=0; EX_Stall=0; ID_Flush=0;
    // directed immediates and link combos
    rnd; ID_Link=0; ID_RegDst=0; ID_SignExtImm=17'h0; step("[REQ_NORMAL_PASS_THROUGH] zero",1);
    rnd; ID_Link=0; ID_RegDst=1; ID_SignExtImm=17'h1FFFF; step("[REQ_NORMAL_PASS_THROUGH] neg",1);
    rnd; ID_Link=1; ID_RegDst=1; ID_SignExtImm=17'h0F7C0; step("[REQ_NORMAL_PASS_THROUGH] link",1);
    rnd; ID_Link=1; ID_RegDst=0; ID_SignExtImm=17'h07FFF; step("[REQ_NORMAL_PASS_THROUGH] pos",1);
    // random with modes
    for (i=0;i<600;i=i+1) begin
      rnd;
      reset = (i%50==7);
      EX_Stall = ($random%4==0);
      ID_Stall = $random; ID_Flush = $random;
      if (i%3==0) begin ID_Stall=0; ID_Flush=0; end
      step("[REQ_EX_STALL] random",1);
    end
    reset=0; EX_Stall=0; ID_Stall=0; ID_Flush=0;
    // stall with changed operand
    rnd; step("[REQ_NORMAL_PASS_THROUGH] pre",1);
    EX_Stall=1; rnd; step("[REQ_EX_STALL] hold",1);
    ID_Stall=1; rnd; step("[REQ_EX_STALL] hold w/ id stall",1);
    ID_Flush=1; rnd; step("[REQ_EX_STALL] hold w/ flush",1);
    EX_Stall=0; ID_Stall=0; ID_Flush=1; rnd; ID_MemRead=1; ID_RegWrite=1; ID_ALUOp=5'h1F;
    step("[REQ_ID_STALL_OR_FLUSH] flush",0);
    ID_Flush=0; ID_Stall=1; rnd; ID_MemWrite=1; step("[REQ_ID_STALL_OR_FLUSH] stall",0);
    ID_Stall=0; rnd; step("[REQ_NORMAL_PASS_THROUGH] recover",1);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
