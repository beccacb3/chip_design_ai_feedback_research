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
  reg e_link, e_rd; reg [4:0] e_op, e_rs, e_rt;
  reg e_mr,e_mw,e_rw,e_trap,e_ex,e_m,e_wrs,e_nrs,e_wrt,e_nrt,e_km,e_bds,e_tc;
  reg [31:0] e_pc,e_d1,e_d2; reg [16:0] e_imm;
  reg [10:0] e_x;      // {m2r,movn,movz,llsc,mbyte,mhalf,msext,left,right,rev,alusrc}
  reg x_known;         // e_x checkable (unspecified on stall/flush)
  reg [31:0] ext; reg [1:0] elrd; reg [10:0] a_x;
  integer i;

  task chk(input [255:0] tag);
    begin
      ext = {{15{e_imm[16]}},e_imm};
      elrd = e_link ? 2'b10 : (e_rd ? 2'b01 : 2'b00);
      a_x = {EX_MemtoReg,EX_Movn,EX_Movz,EX_LLSC,EX_MemByte,EX_MemHalf,EX_MemSignExtend,EX_Left,EX_Right,EX_ReverseEndian,EX_ALUSrcImm};
      if (EX_ALUOp!==e_op) $fatal(1,"FAIL: [%0s] ALUOp exp %h got %h",tag,e_op,EX_ALUOp);
      if (EX_MemRead!==e_mr || EX_MemWrite!==e_mw) $fatal(1,"FAIL: [%0s] MemRead/MemWrite exp %b%b got %b%b",tag,e_mr,e_mw,EX_MemRead,EX_MemWrite);
      if (EX_RegWrite!==e_rw) $fatal(1,"FAIL: [%0s] RegWrite exp %b got %b",tag,e_rw,EX_RegWrite);
      if (x_known && a_x!==e_x) $fatal(1,"FAIL: [%0s] pass-through ctrl bits exp %b got %b",tag,e_x,a_x);
      if (EX_Trap!==e_trap || EX_EX_CanErr!==e_ex || EX_M_CanErr!==e_m) $fatal(1,"FAIL: [%0s] Trap/Err",tag);
      if (EX_WantRsByEX!==e_wrs || EX_NeedRsByEX!==e_nrs || EX_WantRtByEX!==e_wrt || EX_NeedRtByEX!==e_nrt) $fatal(1,"FAIL: [%0s] Want/Need",tag);
      if (EX_Rs!==e_rs || EX_Rt!==e_rt || EX_RestartPC!==e_pc) $fatal(1,"FAIL: [%0s] Rs/Rt/PC",tag);
      if (EX_ReadData1!==e_d1 || EX_ReadData2!==e_d2) $fatal(1,"FAIL: [%0s] Data",tag);
      if (EX_KernelMode!==e_km || EX_IsBDS!==e_bds || EX_TrapCond!==e_tc) $fatal(1,"FAIL: [%0s] KM/BDS/TC",tag);
      if (EX_SignExtImm!==ext) $fatal(1,"FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] %0s imm exp %h got %h",tag,ext,EX_SignExtImm);
      if (EX_Rd!==ext[15:11] || EX_Shamt!==ext[10:6]) $fatal(1,"FAIL: [REQ_EXTRACT_FIELDS] %0s",tag);
      if (EX_Link!==e_link) $fatal(1,"FAIL: [REQ_NORMAL_PASS_THROUGH] %0s link",tag);
      if (EX_LinkRegDst!==elrd) $fatal(1,"FAIL: [REQ_LINK_REG_DST] %0s exp %b got %b",tag,elrd,EX_LinkRegDst);
    end
  endtask

  // Inputs set by caller at negedge; model updated at posedge, check after.
  task step(input [255:0] tag);
    begin
      @(posedge clock);
      if (reset) begin
        e_link=0;e_rd=0;e_op=0;e_rs=0;e_rt=0;e_mr=0;e_mw=0;e_rw=0;e_trap=0;e_ex=0;e_m=0;
        e_wrs=0;e_nrs=0;e_wrt=0;e_nrt=0;e_km=0;e_bds=0;e_tc=0;e_pc=0;e_d1=0;e_d2=0;e_imm=0;
        e_x=0; x_known=1;
      end else if (!EX_Stall) begin
        e_rs=ID_Rs;e_rt=ID_Rt;e_km=ID_KernelMode;e_pc=ID_RestartPC;e_bds=ID_IsBDS;e_tc=ID_TrapCond;
        e_d1=ID_ReadData1;e_d2=ID_ReadData2;e_imm=ID_SignExtImm;e_rd=ID_RegDst;e_link=ID_Link;
        if (ID_Stall||ID_Flush) begin
          e_op=0;e_mr=0;e_mw=0;e_rw=0;e_trap=0;e_ex=0;e_m=0;e_wrs=0;e_nrs=0;e_wrt=0;e_nrt=0;
          x_known=0;
        end else begin
          e_op=ID_ALUOp;e_mr=ID_MemRead;e_mw=ID_MemWrite;e_rw=ID_RegWrite;e_trap=ID_Trap;
          e_ex=ID_EX_CanErr;e_m=ID_M_CanErr;e_wrs=ID_WantRsByEX;e_nrs=ID_NeedRsByEX;e_wrt=ID_WantRtByEX;e_nrt=ID_NeedRtByEX;
          e_x={ID_MemtoReg,ID_Movn,ID_Movz,ID_LLSC,ID_MemByte,ID_MemHalf,ID_MemSignExtend,ID_Left,ID_Right,ID_ReverseEndian,ID_ALUSrcImm};
          x_known=1;
        end
      end
      #1;
      chk(tag);
      @(negedge clock);
    end
  endtask

  task rnd;
    begin
      ID_Link=$random;ID_RegDst=$random;ID_ALUOp=$random;ID_MemRead=$random;ID_MemWrite=$random;
      ID_RegWrite=$random;ID_MemtoReg=$random;ID_Rs=$random;ID_Rt=$random;ID_WantRsByEX=$random;
      ID_NeedRsByEX=$random;ID_WantRtByEX=$random;ID_NeedRtByEX=$random;ID_KernelMode=$random;
      ID_RestartPC=$random;ID_IsBDS=$random;ID_Trap=$random;ID_TrapCond=$random;ID_EX_CanErr=$random;
      ID_M_CanErr=$random;ID_ReadData1=$random;ID_ReadData2=$random;ID_SignExtImm=$random;
      ID_Movn=$random;ID_Movz=$random;ID_LLSC=$random;ID_MemByte=$random;ID_MemHalf=$random;
      ID_MemSignExtend=$random;ID_Left=$random;ID_Right=$random;ID_ReverseEndian=$random;ID_ALUSrcImm=$random;
    end
  endtask

  task allones;
    begin
      ID_Link=1;ID_RegDst=1;ID_ALUOp=5'h1F;ID_MemRead=1;ID_MemWrite=1;ID_RegWrite=1;ID_MemtoReg=1;
      ID_WantRsByEX=1;ID_NeedRsByEX=1;ID_WantRtByEX=1;ID_NeedRtByEX=1;ID_Trap=1;ID_EX_CanErr=1;ID_M_CanErr=1;
      ID_Rs=5'h1F;ID_Rt=5'h15;ID_ReadData1=32'hDEADBEEF;ID_ReadData2=32'h12345678;ID_RestartPC=32'h80001234;
      ID_KernelMode=1;ID_IsBDS=1;ID_TrapCond=1;
      ID_Movn=1;ID_Movz=1;ID_LLSC=1;ID_MemByte=1;ID_MemHalf=1;ID_MemSignExtend=1;ID_Left=1;ID_Right=1;ID_ReverseEndian=1;ID_ALUSrcImm=1;
    end
  endtask

  initial begin
    e_link=0;e_rd=0;e_op=0;e_rs=0;e_rt=0;e_mr=0;e_mw=0;e_rw=0;e_trap=0;e_ex=0;e_m=0;
    e_wrs=0;e_nrs=0;e_wrt=0;e_nrt=0;e_km=0;e_bds=0;e_tc=0;e_pc=0;e_d1=0;e_d2=0;e_imm=0;e_x=0;x_known=0;
    @(negedge clock);
    // reset scenarios
    reset=1; rnd; step("[REQ_RESET] reset_active");
    allones; reset=1; EX_Stall=1; step("[REQ_RESET] reset_with_stall");
    allones; reset=1; EX_Stall=0; ID_Flush=1; step("[REQ_RESET] reset_with_flush");
    reset=0; ID_Flush=0; EX_Stall=0;
    // immediates / link / fields
    rnd; ID_Link=0; ID_RegDst=0; ID_SignExtImm=17'h0; step("[REQ_NORMAL_PASS_THROUGH] zero_immediate rt_destination");
    rnd; ID_Link=0; ID_RegDst=1; ID_SignExtImm=17'h1FFFF; step("[REQ_SIGN_EXTEND_IMMEDIATE] negative_immediate rd_destination");
    rnd; ID_Link=1; ID_RegDst=1; ID_SignExtImm=17'h0F7C0; step("[REQ_LINK_REG_DST] link_operation");
    rnd; ID_Link=1; ID_RegDst=0; ID_SignExtImm=17'h07FFF; step("[REQ_SIGN_EXTEND_IMMEDIATE] positive_immediate");
    rnd; ID_Link=0; ID_RegDst=0; ID_SignExtImm=17'h0F800; step("[REQ_EXTRACT_FIELDS] rd_field_nonzero");
    rnd; ID_Link=0; ID_RegDst=1; ID_SignExtImm=17'h007C0; step("[REQ_EXTRACT_FIELDS] shamt_field_nonzero");
    rnd; ID_SignExtImm=17'h0003F; step("[REQ_EXTRACT_FIELDS] both_fields_zero");
    rnd; ID_SignExtImm=17'h10000; step("[REQ_SIGN_EXTEND_IMMEDIATE] min_negative");
    // normal with all ones
    allones; ID_SignExtImm=17'h12345; step("[REQ_NORMAL_PASS_THROUGH] all_ones");
    // EX stall hold with changed operands
    EX_Stall=1; rnd; step("[REQ_EX_STALL] ex_stall_active");
    ID_Stall=1; rnd; step("[REQ_EX_STALL] ex_stall_with_id_stall");
    ID_Flush=1; rnd; step("[REQ_EX_STALL] ex_stall_with_flush");
    ID_Stall=0; ID_Flush=0; rnd; step("[REQ_EX_STALL] stall_with_changed_operand");
    // ID flush / stall
    EX_Stall=0; ID_Flush=1; allones; step("[REQ_ID_STALL_OR_FLUSH] id_flush_with_memread");
    ID_Flush=0; ID_Stall=1; allones; step("[REQ_ID_STALL_OR_FLUSH] id_stall_with_aluop");
    ID_Stall=1; rnd; ID_RegWrite=1; step("[REQ_ID_STALL_OR_FLUSH] stall_with_register_write");
    ID_Stall=0; ID_Flush=1; rnd; ID_MemWrite=1; step("[REQ_ID_STALL_OR_FLUSH] flush_with_memory_write");
    ID_Flush=0; rnd; step("[REQ_NORMAL_PASS_THROUGH] recover");
    // random mix
    for (i=0;i<800;i=i+1) begin
      rnd;
      reset = (i%50==7);
      EX_Stall = ($random%4==0);
      ID_Stall = $random; ID_Flush = $random;
      if (i%3==0) begin ID_Stall=0; ID_Flush=0; end
      step("[REQ_EX_STALL] random");
    end
    reset=0; EX_Stall=0; ID_Stall=0; ID_Flush=0;
    rnd; step("[REQ_NORMAL_PASS_THROUGH] final");
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
