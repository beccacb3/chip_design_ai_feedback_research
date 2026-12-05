module tb_REQ_EX_STALL;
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
        $fatal(1, "FAIL: [REQ_EX_STALL] state changed during stall (%0s)", nm);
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
      if (EX_RestartPC!==(32'h2A5C_3E96^32'h1234_0000)) $fatal(1, "FAIL: [REQ_EX_STALL] initial load failed");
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
        $fatal(1, "FAIL: [REQ_EX_STALL] not updated after stall release (%0s)", nm);
    end
  endtask

  initial begin
    reset=1; @(negedge clock); @(negedge clock); reset=0;
    stall_case(0,0,"ex_stall_active");
    stall_case(0,1,"ex_stall_with_id_stall");
    stall_case(1,0,"ex_stall_with_flush");
    stall_case(1,1,"stall_flush_idstall");
    $display("PASS: [REQ_EX_STALL]");
    $finish;
  end
endmodule
