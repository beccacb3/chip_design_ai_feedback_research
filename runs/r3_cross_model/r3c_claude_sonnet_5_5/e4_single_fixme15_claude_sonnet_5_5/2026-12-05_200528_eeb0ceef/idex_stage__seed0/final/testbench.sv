module tb;
  reg clock=0, reset=0, ID_Flush=0, ID_Stall=0, EX_Stall=0;
  reg ID_Link=0, ID_RegDst=0, ID_ALUSrcImm=0;
  reg [4:0] ID_ALUOp=0;
  reg ID_Movn=0, ID_Movz=0, ID_LLSC=0, ID_MemRead=0, ID_MemWrite=0, ID_MemByte=0, ID_MemHalf=0, ID_MemSignExtend=0, ID_Left=0, ID_Right=0, ID_RegWrite=0, ID_MemtoReg=0, ID_ReverseEndian=0;
  reg [4:0] ID_Rs=0, ID_Rt=0;
  reg ID_WantRsByEX=0, ID_NeedRsByEX=0, ID_WantRtByEX=0, ID_NeedRtByEX=0, ID_KernelMode=0;
  reg [31:0] ID_RestartPC=0, ID_ReadData1=0, ID_ReadData2=0;
  reg ID_IsBDS=0, ID_Trap=0, ID_TrapCond=0, ID_EX_CanErr=0, ID_M_CanErr=0;
  reg [16:0] ID_SignExtImm=0;
  wire EX_Link, EX_ALUSrcImm, EX_Movn, EX_Movz, EX_LLSC, EX_MemRead, EX_MemWrite, EX_MemByte, EX_MemHalf, EX_MemSignExtend, EX_Left, EX_Right, EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
  wire [1:0] EX_LinkRegDst;
  wire [4:0] EX_ALUOp, EX_Rs, EX_Rt, EX_Rd, EX_Shamt;
  wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX, EX_KernelMode, EX_IsBDS, EX_Trap, EX_TrapCond, EX_EX_CanErr, EX_M_CanErr;
  wire [31:0] EX_RestartPC, EX_ReadData1, EX_ReadData2, EX_SignExtImm;

  IDEX_Stage d(.*);

  reg [31:0] seed=32'h1234;
  reg [31:0] e_imm; reg [16:0] imm_q; reg e_link, e_rd;

  task fail(input [255:0] m); begin $fatal(1,"FAIL: %0s", m); end endtask

  task rnd_inputs;
    begin
      seed = seed*1664525+1013904223;
      {ID_Link,ID_RegDst,ID_ALUSrcImm,ID_Movn,ID_Movz,ID_LLSC,ID_MemRead,ID_MemWrite,ID_MemByte,ID_MemHalf,ID_MemSignExtend,ID_Left,ID_Right,ID_RegWrite,ID_MemtoReg,ID_ReverseEndian} = seed[31:16] | 16'h0;
      ID_ALUOp = seed[4:0]|5'h1;
      ID_Rs=seed[9:5]; ID_Rt=seed[14:10];
      {ID_WantRsByEX,ID_NeedRsByEX,ID_WantRtByEX,ID_NeedRtByEX,ID_KernelMode}=5'h1f;
      ID_IsBDS=1; ID_Trap=1; ID_TrapCond=1; ID_EX_CanErr=1; ID_M_CanErr=1;
      ID_MemRead=1; ID_MemWrite=1; ID_RegWrite=1;
      seed = seed*1664525+1013904223; ID_RestartPC=seed;
      seed = seed*1664525+1013904223; ID_ReadData1=seed;
      seed = seed*1664525+1013904223; ID_ReadData2=seed;
      seed = seed*1664525+1013904223; ID_SignExtImm=seed[20:4];
    end
  endtask

  task chk_comb(input [255:0] tag);
    begin
      e_imm = {{15{imm_q[16]}}, imm_q};
      if (EX_SignExtImm !== e_imm) fail("[REQ_SIGN_EXTEND_IMMEDIATE] signext");
      if (EX_Rd !== e_imm[15:11]) fail("[REQ_EXTRACT_FIELDS] rd");
      if (EX_Shamt !== e_imm[10:6]) fail("[REQ_EXTRACT_FIELDS] shamt");
      if (EX_Link) begin if (EX_LinkRegDst !== 2'b10) fail("[REQ_LINK_REG_DST] link"); end
      else if (EX_LinkRegDst !== 2'b00 && EX_LinkRegDst !== 2'b01) fail("[REQ_LINK_REG_DST] range");
    end
  endtask

  task clk; begin #5 clock=1; #1; #4 clock=0; #1; end endtask

  task chk_capture_common;
    begin
      if (EX_Rs!==ID_Rs || EX_Rt!==ID_Rt) fail("[REQ_NORMAL_PASS_THROUGH] rs/rt");
      if (EX_RestartPC!==ID_RestartPC) fail("[REQ_NORMAL_PASS_THROUGH] pc");
      if (EX_ReadData1!==ID_ReadData1 || EX_ReadData2!==ID_ReadData2) fail("[REQ_NORMAL_PASS_THROUGH] data");
      imm_q = ID_SignExtImm;
      chk_comb("c");
    end
  endtask

  task chk_cleared;
    begin
      if (EX_ALUOp!==0||EX_MemRead!==0||EX_MemWrite!==0||EX_RegWrite!==0||EX_Trap!==0||EX_EX_CanErr!==0||EX_M_CanErr!==0||
          EX_WantRsByEX!==0||EX_NeedRsByEX!==0||EX_WantRtByEX!==0||EX_NeedRtByEX!==0)
        fail("[REQ_ID_STALL_OR_FLUSH] not cleared");
    end
  endtask

  task chk_zero;
    begin
      if (EX_Link!==0||EX_ALUOp!==0||EX_MemRead!==0||EX_MemWrite!==0||EX_RegWrite!==0||EX_Trap!==0||EX_EX_CanErr!==0||EX_M_CanErr!==0||
          EX_Rs!==0||EX_Rt!==0||EX_RestartPC!==0||EX_ReadData1!==0||EX_ReadData2!==0||EX_SignExtImm!==0||EX_KernelMode!==0||
          EX_WantRsByEX!==0||EX_NeedRsByEX!==0||EX_WantRtByEX!==0||EX_NeedRtByEX!==0||EX_Movn!==0||EX_Movz!==0||EX_LLSC!==0||
          EX_IsBDS!==0||EX_TrapCond!==0||EX_ALUSrcImm!==0||EX_LinkRegDst!==0||EX_Rd!==0||EX_Shamt!==0)
        fail("[REQ_RESET] not zero");
    end
  endtask

  reg [31:0] s_pc, s_d1, s_d2, s_imm; reg [4:0] s_rs, s_alu; reg s_mr;
  integer i;

  initial begin
    // reset variants
    rnd_inputs; reset=1; clk; chk_zero;
    ID_Stall=1; clk; chk_zero; ID_Stall=0; ID_Flush=1; clk; chk_zero;
    ID_Flush=0; EX_Stall=1; clk; chk_zero; EX_Stall=0; reset=0;

    // normal
    for (i=0;i<20;i=i+1) begin
      rnd_inputs; clk;
      chk_capture_common;
      if (EX_ALUOp!==ID_ALUOp||EX_MemRead!==1||EX_MemWrite!==1||EX_RegWrite!==1||EX_Trap!==1||EX_EX_CanErr!==1||EX_M_CanErr!==1||
          EX_WantRsByEX!==1||EX_NeedRtByEX!==1||EX_KernelMode!==1||EX_IsBDS!==1||EX_TrapCond!==1||
          EX_Link!==ID_Link||EX_ALUSrcImm!==ID_ALUSrcImm||EX_Movn!==ID_Movn||EX_Movz!==ID_Movz||EX_LLSC!==ID_LLSC||
          EX_MemByte!==ID_MemByte||EX_MemHalf!==ID_MemHalf||EX_MemSignExtend!==ID_MemSignExtend||EX_Left!==ID_Left||
          EX_Right!==ID_Right||EX_MemtoReg!==ID_MemtoReg||EX_ReverseEndian!==ID_ReverseEndian)
        fail("[REQ_NORMAL_PASS_THROUGH] ctrl");
    end

    // link/rd/rt destination
    ID_Link=1; clk; if (EX_LinkRegDst!==2'b10) fail("[REQ_LINK_REG_DST] link");
    ID_Link=0; ID_RegDst=1; clk; if (EX_LinkRegDst!==2'b01) fail("[REQ_LINK_REG_DST] rd");
    ID_RegDst=0; clk; if (EX_LinkRegDst!==2'b00) fail("[REQ_LINK_REG_DST] rt");
    ID_Link=1; ID_RegDst=1; clk; if (EX_LinkRegDst!==2'b10) fail("[REQ_LINK_REG_DST] link+rd");

    // immediates
    ID_SignExtImm=17'h0; clk; imm_q=0; chk_comb("z");
    if (EX_Rd!==0||EX_Shamt!==0) fail("[REQ_EXTRACT_FIELDS] zero");
    ID_SignExtImm=17'h0ABCD; clk; imm_q=ID_SignExtImm; chk_comb("p");
    if (EX_SignExtImm!==32'h0000ABCD) fail("[REQ_SIGN_EXTEND_IMMEDIATE] pos");
    ID_SignExtImm=17'h1ABCD; clk; imm_q=ID_SignExtImm; chk_comb("n");
    if (EX_SignExtImm!==32'hFFFFABCD) fail("[REQ_SIGN_EXTEND_IMMEDIATE] neg");
    ID_SignExtImm=17'h0F800; clk; if (EX_Rd!==5'h1f||EX_Shamt!==0) fail("[REQ_EXTRACT_FIELDS] rd");
    ID_SignExtImm=17'h007C0; clk; if (EX_Rd!==0||EX_Shamt!==5'h1f) fail("[REQ_EXTRACT_FIELDS] shamt");

    // EX stall: hold, even with flush / id_stall / changed inputs
    rnd_inputs; clk;
    s_pc=EX_RestartPC; s_d1=EX_ReadData1; s_d2=EX_ReadData2; s_imm=EX_SignExtImm; s_rs=EX_Rs; s_alu=EX_ALUOp; s_mr=EX_MemRead;
    for (i=0;i<3;i=i+1) begin
      EX_Stall=1; ID_Flush=(i==1); ID_Stall=(i==2);
      ID_RestartPC=~s_pc; ID_ReadData1=~s_d1; ID_ReadData2=~s_d2; ID_SignExtImm=~ID_SignExtImm; ID_Rs=~s_rs; ID_ALUOp=~s_alu; ID_MemRead=0;
      clk;
      if (EX_RestartPC!==s_pc||EX_ReadData1!==s_d1||EX_ReadData2!==s_d2||EX_SignExtImm!==s_imm||EX_Rs!==s_rs||EX_ALUOp!==s_alu||EX_MemRead!==s_mr)
        fail("[REQ_EX_STALL] not held");
    end
    EX_Stall=0; ID_Flush=0; ID_Stall=0;

    // id stall / flush
    for (i=0;i<2;i=i+1) begin
      rnd_inputs; ID_Stall=(i==0); ID_Flush=(i==1); clk;
      chk_cleared; chk_capture_common;
    end
    ID_Stall=1; ID_Flush=1; rnd_inputs; clk; chk_cleared; chk_capture_common;
    ID_Stall=0; ID_Flush=0;
    rnd_inputs; clk; if (EX_MemRead!==1) fail("[REQ_NORMAL_PASS_THROUGH] resume");

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
