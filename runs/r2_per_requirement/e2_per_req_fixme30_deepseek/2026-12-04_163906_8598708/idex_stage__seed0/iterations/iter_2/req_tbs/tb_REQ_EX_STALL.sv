`timescale 1ns/1ps

module tb_REQ_EX_STALL;
    // DUT signals
    reg clock = 0;
    reg reset = 0;
    reg ID_Flush = 0;
    reg ID_Stall = 0;
    reg EX_Stall = 0;
    reg ID_Link = 0;
    reg ID_RegDst = 0;
    reg ID_ALUSrcImm = 0;
    reg [4:0] ID_ALUOp = 0;
    reg ID_Movn = 0;
    reg ID_Movz = 0;
    reg ID_LLSC = 0;
    reg ID_MemRead = 0;
    reg ID_MemWrite = 0;
    reg ID_MemByte = 0;
    reg ID_MemHalf = 0;
    reg ID_MemSignExtend = 0;
    reg ID_Left = 0;
    reg ID_Right = 0;
    reg ID_RegWrite = 0;
    reg ID_MemtoReg = 0;
    reg ID_ReverseEndian = 0;
    reg [4:0] ID_Rs = 0;
    reg [4:0] ID_Rt = 0;
    reg ID_WantRsByEX = 0;
    reg ID_NeedRsByEX = 0;
    reg ID_WantRtByEX = 0;
    reg ID_NeedRtByEX = 0;
    reg ID_KernelMode = 0;
    reg [31:0] ID_RestartPC = 0;
    reg ID_IsBDS = 0;
    reg ID_Trap = 0;
    reg ID_TrapCond = 0;
    reg ID_EX_CanErr = 0;
    reg ID_M_CanErr = 0;
    reg [31:0] ID_ReadData1 = 0;
    reg [31:0] ID_ReadData2 = 0;
    reg [16:0] ID_SignExtImm = 0;
    
    // DUT outputs
    wire EX_Link;
    wire [1:0] EX_LinkRegDst;
    wire EX_ALUSrcImm;
    wire [4:0] EX_ALUOp;
    wire EX_Movn;
    wire EX_Movz;
    wire EX_LLSC;
    wire EX_MemRead;
    wire EX_MemWrite;
    wire EX_MemByte;
    wire EX_MemHalf;
    wire EX_MemSignExtend;
    wire EX_Left;
    wire EX_Right;
    wire EX_RegWrite;
    wire EX_MemtoReg;
    wire EX_ReverseEndian;
    wire [4:0] EX_Rs;
    wire [4:0] EX_Rt;
    wire EX_WantRsByEX;
    wire EX_NeedRsByEX;
    wire EX_WantRtByEX;
    wire EX_NeedRtByEX;
    wire EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire EX_IsBDS;
    wire EX_Trap;
    wire EX_TrapCond;
    wire EX_EX_CanErr;
    wire EX_M_CanErr;
    wire [31:0] EX_ReadData1;
    wire [31:0] EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0] EX_Rd;
    wire [4:0] EX_Shamt;
    
    // DUT instantiation
    IDEX_Stage dut (
        .clock(clock),
        .reset(reset),
        .ID_Flush(ID_Flush),
        .ID_Stall(ID_Stall),
        .EX_Stall(EX_Stall),
        .ID_Link(ID_Link),
        .ID_RegDst(ID_RegDst),
        .ID_ALUSrcImm(ID_ALUSrcImm),
        .ID_ALUOp(ID_ALUOp),
        .ID_Movn(ID_Movn),
        .ID_Movz(ID_Movz),
        .ID_LLSC(ID_LLSC),
        .ID_MemRead(ID_MemRead),
        .ID_MemWrite(ID_MemWrite),
        .ID_MemByte(ID_MemByte),
        .ID_MemHalf(ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left(ID_Left),
        .ID_Right(ID_Right),
        .ID_RegWrite(ID_RegWrite),
        .ID_MemtoReg(ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs(ID_Rs),
        .ID_Rt(ID_Rt),
        .ID_WantRsByEX(ID_WantRsByEX),
        .ID_NeedRsByEX(ID_NeedRsByEX),
        .ID_WantRtByEX(ID_WantRtByEX),
        .ID_NeedRtByEX(ID_NeedRtByEX),
        .ID_KernelMode(ID_KernelMode),
        .ID_RestartPC(ID_RestartPC),
        .ID_IsBDS(ID_IsBDS),
        .ID_Trap(ID_Trap),
        .ID_TrapCond(ID_TrapCond),
        .ID_EX_CanErr(ID_EX_CanErr),
        .ID_M_CanErr(ID_M_CanErr),
        .ID_ReadData1(ID_ReadData1),
        .ID_ReadData2(ID_ReadData2),
        .ID_SignExtImm(ID_SignExtImm),
        .EX_Link(EX_Link),
        .EX_LinkRegDst(EX_LinkRegDst),
        .EX_ALUSrcImm(EX_ALUSrcImm),
        .EX_ALUOp(EX_ALUOp),
        .EX_Movn(EX_Movn),
        .EX_Movz(EX_Movz),
        .EX_LLSC(EX_LLSC),
        .EX_MemRead(EX_MemRead),
        .EX_MemWrite(EX_MemWrite),
        .EX_MemByte(EX_MemByte),
        .EX_MemHalf(EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left(EX_Left),
        .EX_Right(EX_Right),
        .EX_RegWrite(EX_RegWrite),
        .EX_MemtoReg(EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs(EX_Rs),
        .EX_Rt(EX_Rt),
        .EX_WantRsByEX(EX_WantRsByEX),
        .EX_NeedRsByEX(EX_NeedRsByEX),
        .EX_WantRtByEX(EX_WantRtByEX),
        .EX_NeedRtByEX(EX_NeedRtByEX),
        .EX_KernelMode(EX_KernelMode),
        .EX_RestartPC(EX_RestartPC),
        .EX_IsBDS(EX_IsBDS),
        .EX_Trap(EX_Trap),
        .EX_TrapCond(EX_TrapCond),
        .EX_EX_CanErr(EX_EX_CanErr),
        .EX_M_CanErr(EX_M_CanErr),
        .EX_ReadData1(EX_ReadData1),
        .EX_ReadData2(EX_ReadData2),
        .EX_SignExtImm(EX_SignExtImm),
        .EX_Rd(EX_Rd),
        .EX_Shamt(EX_Shamt)
    );
    
    // Clock generation
    always #5 clock = ~clock;
    
    // Task to apply reset
    task apply_reset();
        begin
            reset = 1;
            @(negedge clock);
            @(negedge clock);
            reset = 0;
            @(negedge clock);
        end
    endtask
    
    // Task to set all inputs to a known pattern
    task set_inputs(
        input [4:0] aluop,
        input [4:0] rs,
        input [4:0] rt,
        input [31:0] rd1,
        input [31:0] rd2,
        input [16:0] imm,
        input link,
        input regdst,
        input alusrcimm,
        input movn,
        input movz,
        input llsc,
        input memread,
        input memwrite,
        input membyte,
        input memhalf,
        input memsignextend,
        input left,
        input right,
        input regwrite,
        input memtoreg,
        input reverseendian,
        input wantrs,
        input needrs,
        input wantrt,
        input needrt,
        input kernelmode,
        input [31:0] restartpc,
        input isbds,
        input trap,
        input trapcond,
        input excanerr,
        input mcanerr
    );
        begin
            ID_ALUOp = aluop;
            ID_Rs = rs;
            ID_Rt = rt;
            ID_ReadData1 = rd1;
            ID_ReadData2 = rd2;
            ID_SignExtImm = imm;
            ID_Link = link;
            ID_RegDst = regdst;
            ID_ALUSrcImm = alusrcimm;
            ID_Movn = movn;
            ID_Movz = movz;
            ID_LLSC = llsc;
            ID_MemRead = memread;
            ID_MemWrite = memwrite;
            ID_MemByte = membyte;
            ID_MemHalf = memhalf;
            ID_MemSignExtend = memsignextend;
            ID_Left = left;
            ID_Right = right;
            ID_RegWrite = regwrite;
            ID_MemtoReg = memtoreg;
            ID_ReverseEndian = reverseendian;
            ID_WantRsByEX = wantrs;
            ID_NeedRsByEX = needrs;
            ID_WantRtByEX = wantrt;
            ID_NeedRtByEX = needrt;
            ID_KernelMode = kernelmode;
            ID_RestartPC = restartpc;
            ID_IsBDS = isbds;
            ID_Trap = trap;
            ID_TrapCond = trapcond;
            ID_EX_CanErr = excanerr;
            ID_M_CanErr = mcanerr;
        end
    endtask
    
    // Task to check all outputs match expected values
    task check_outputs(
        input [4:0] exp_aluop,
        input [4:0] exp_rs,
        input [4:0] exp_rt,
        input [31:0] exp_rd1,
        input [31:0] exp_rd2,
        input [31:0] exp_imm,
        input exp_link,
        input exp_regdst,
        input exp_alusrcimm,
        input exp_movn,
        input exp_movz,
        input exp_llsc,
        input exp_memread,
        input exp_memwrite,
        input exp_membbyte,
        input exp_memhalf,
        input exp_memsignextend,
        input exp_left,
        input exp_right,
        input exp_regwrite,
        input exp_memtoreg,
        input exp_reverseendian,
        input exp_wantrs,
        input exp_needrs,
        input exp_wantrt,
        input exp_needrt,
        input exp_kernelmode,
        input [31:0] exp_restartpc,
        input exp_isbds,
        input exp_trap,
        input exp_trapcond,
        input exp_excanerr,
        input exp_mcanerr,
        input [1:0] exp_linkregdst,
        input [4:0] exp_rd,
        input [4:0] exp_shamt
    );
        begin
            if (EX_ALUOp !== exp_aluop)
                $fatal(1, "FAIL: [REQ_EX_STALL] ALUOp mismatch: expected %0d, got %0d", exp_aluop, EX_ALUOp);
            if (EX_Rs !== exp_rs)
                $fatal(1, "FAIL: [REQ_EX_STALL] Rs mismatch: expected %0d, got %0d", exp_rs, EX_Rs);
            if (EX_Rt !== exp_rt)
                $fatal(1, "FAIL: [REQ_EX_STALL] Rt mismatch: expected %0d, got %0d", exp_rt, EX_Rt);
            if (EX_ReadData1 !== exp_rd1)
                $fatal(1, "FAIL: [REQ_EX_STALL] ReadData1 mismatch: expected %0d, got %0d", exp_rd1, EX_ReadData1);
            if (EX_ReadData2 !== exp_rd2)
                $fatal(1, "FAIL: [REQ_EX_STALL] ReadData2 mismatch: expected %0d, got %0d", exp_rd2, EX_ReadData2);
            if (EX_SignExtImm !== exp_imm)
                $fatal(1, "FAIL: [REQ_EX_STALL] SignExtImm mismatch: expected %0d, got %0d", exp_imm, EX_SignExtImm);
            if (EX_Link !== exp_link)
                $fatal(1, "FAIL: [REQ_EX_STALL] Link mismatch: expected %0d, got %0d", exp_link, EX_Link);
            if (EX_ALUSrcImm !== exp_alusrcimm)
                $fatal(1, "FAIL: [REQ_EX_STALL] ALUSrcImm mismatch: expected %0d, got %0d", exp_alusrcimm, EX_ALUSrcImm);
            if (EX_Movn !== exp_movn)
                $fatal(1, "FAIL: [REQ_EX_STALL] Movn mismatch: expected %0d, got %0d", exp_movn, EX_Movn);
            if (EX_Movz !== exp_movz)
                $fatal(1, "FAIL: [REQ_EX_STALL] Movz mismatch: expected %0d, got %0d", exp_movz, EX_Movz);
            if (EX_LLSC !== exp_llsc)
                $fatal(1, "FAIL: [REQ_EX_STALL] LLSC mismatch: expected %0d, got %0d", exp_llsc, EX_LLSC);
            if (EX_MemRead !== exp_memread)
                $fatal(1, "FAIL: [REQ_EX_STALL] MemRead mismatch: expected %0d, got %0d", exp_memread, EX_MemRead);
            if (EX_MemWrite !== exp_memwrite)
                $fatal(1, "FAIL: [REQ_EX_STALL] MemWrite mismatch: expected %0d, got %0d", exp_memwrite, EX_MemWrite);
            if (EX_MemByte !== exp_membbyte)
                $fatal(1, "FAIL: [REQ_EX_STALL] MemByte mismatch: expected %0d, got %0d", exp_membbyte, EX_MemByte);
            if (EX_MemHalf !== exp_memhalf)
                $fatal(1, "FAIL: [REQ_EX_STALL] MemHalf mismatch: expected %0d, got %0d", exp_memhalf, EX_MemHalf);
            if (EX_MemSignExtend !== exp_memsignextend)
                $fatal(1, "FAIL: [REQ_EX_STALL] MemSignExtend mismatch: expected %0d, got %0d", exp_memsignextend, EX_MemSignExtend);
            if (EX_Left !== exp_left)
                $fatal(1, "FAIL: [REQ_EX_STALL] Left mismatch: expected %0d, got %0d", exp_left, EX_Left);
            if (EX_Right !== exp_right)
                $fatal(1, "FAIL: [REQ_EX_STALL] Right mismatch: expected %0d, got %0d", exp_right, EX_Right);
            if (EX_RegWrite !== exp_regwrite)
                $fatal(1, "FAIL: [REQ_EX_STALL] RegWrite mismatch: expected %0d, got %0d", exp_regwrite, EX_RegWrite);
            if (EX_MemtoReg !== exp_memtoreg)
                $fatal(1, "FAIL: [REQ_EX_STALL] MemtoReg mismatch: expected %0d, got %0d", exp_memtoreg, EX_MemtoReg);
            if (EX_ReverseEndian !== exp_reverseendian)
                $fatal(1, "FAIL: [REQ_EX_STALL] ReverseEndian mismatch: expected %0d, got %0d", exp_reverseendian, EX_ReverseEndian);
            if (EX_WantRsByEX !== exp_wantrs)
                $fatal(1, "FAIL: [REQ_EX_STALL] WantRsByEX mismatch: expected %0d, got %0d", exp_wantrs, EX_WantRsByEX);
            if (EX_NeedRsByEX !== exp_needrs)
                $fatal(1, "FAIL: [REQ_EX_STALL] NeedRsByEX mismatch: expected %0d, got %0d", exp_needrs, EX_NeedRsByEX);
            if (EX_WantRtByEX !== exp_wantrt)
                $fatal(1, "FAIL: [REQ_EX_STALL] WantRtByEX mismatch: expected %0d, got %0d", exp_wantrt, EX_WantRtByEX);
            if (EX_NeedRtByEX !== exp_needrt)
                $fatal(1, "FAIL: [REQ_EX_STALL] NeedRtByEX mismatch: expected %0d, got %0d", exp_needrt, EX_NeedRtByEX);
            if (EX_KernelMode !== exp_kernelmode)
                $fatal(1, "FAIL: [REQ_EX_STALL] KernelMode mismatch: expected %0d, got %0d", exp_kernelmode, EX_KernelMode);
            if (EX_RestartPC !== exp_restartpc)
                $fatal(1, "FAIL: [REQ_EX_STALL] RestartPC mismatch: expected %0d, got %0d", exp_restartpc, EX_RestartPC);
            if (EX_IsBDS !== exp_isbds)
                $fatal(1, "FAIL: [REQ_EX_STALL] IsBDS mismatch: expected %0d, got %0d", exp_isbds, EX_IsBDS);
            if (EX_Trap !== exp_trap)
                $fatal(1, "FAIL: [REQ_EX_STALL] Trap mismatch: expected %0d, got %0d", exp_trap, EX_Trap);
            if (EX_TrapCond !== exp_trapcond)
                $fatal(1, "FAIL: [REQ_EX_STALL] TrapCond mismatch: expected %0d, got %0d", exp_trapcond, EX_TrapCond);
            if (EX_EX_CanErr !== exp_excanerr)
                $fatal(1, "FAIL: [REQ_EX_STALL] EX_CanErr mismatch: expected %0d, got %0d", exp_excanerr, EX_EX_CanErr);
            if (EX_M_CanErr !== exp_mcanerr)
                $fatal(1, "FAIL: [REQ_EX_STALL] M_CanErr mismatch: expected %0d, got %0d", exp_mcanerr, EX_M_CanErr);
            if (EX_LinkRegDst !== exp_linkregdst)
                $fatal(1, "FAIL: [REQ_EX_STALL] LinkRegDst mismatch: expected %0d, got %0d", exp_linkregdst, EX_LinkRegDst);
            if (EX_Rd !== exp_rd)
                $fatal(1, "FAIL: [REQ_EX_STALL] Rd mismatch: expected %0d, got %0d", exp_rd, EX_Rd);
            if (EX_Shamt !== exp_shamt)
                $fatal(1, "FAIL: [REQ_EX_STALL] Shamt mismatch: expected %0d, got %0d", exp_shamt, EX_Shamt);
        end
    endtask
    
    // Helper task to compute expected combinational outputs from current ID_SignExtImm
    task compute_expected(
        input [16:0] imm_in,
        input link_in,
        input regdst_in,
        output [31:0] exp_imm,
        output [4:0] exp_rd,
        output [4:0] exp_shamt,
        output [1:0] exp_linkregdst
    );
        begin
            exp_imm = {{15{imm_in[16]}}, imm_in};
            exp_rd = exp_imm[20:16];
            exp_shamt = exp_imm[10:6];
            exp_linkregdst = (link_in) ? 2'b10 : (regdst_in ? 2'b01 : 2'b00);
        end
    endtask
    
    // Test scenario 1: ex_stall_active
    task test_ex_stall_active();
        reg [31:0] exp_imm;
        reg [4:0] exp_rd;
        reg [4:0] exp_shamt;
        reg [1:0] exp_linkregdst;
        begin
            // Reset and load initial values
            apply_reset();
            
            // Set initial inputs
            set_inputs(5'b10101, 5'b00001, 5'b00010, 32'h11111111, 32'h22222222, 
                      17'b10000000000000001, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0, 1'b1,
                      1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1,
                      1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 32'hAAAAAAAA, 1'b1,
                      1'b1, 1'b0, 1'b1, 1'b1);
            
            // Let data through
            ID_Stall = 0;
            EX_Stall = 0;
            ID_Flush = 0;
            @(negedge clock);
            @(negedge clock);
            
            // Compute expected values
            compute_expected(ID_SignExtImm, ID_Link, ID_RegDst, exp_imm, exp_rd, exp_shamt, exp_linkregdst);
            
            // Check initial load
            check_outputs(5'b10101, 5'b00001, 5'b00010, 32'h11111111, 32'h22222222,
                         exp_imm, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1,
                         1'b0, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1,
                         1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 32'hAAAAAAAA, 1'b1,
                         1'b1, 1'b0, 1'b1, 1'b1, exp_linkregdst, exp_rd, exp_shamt);
            
            // Now assert EX_Stall and change inputs
            EX_Stall = 1;
            set_inputs(5'b01010, 5'b00011, 5'b00100, 32'h33333333, 32'h44444444,
                      17'b01111111111111111, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0,
                      1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0,
                      1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 32'h55555555, 1'b0,
                      1'b0, 1'b1, 1'b0, 1'b0);
            
            // Wait for clock edge
            @(negedge clock);
            @(negedge clock);
            
            // Check outputs still hold old values
            check_outputs(5'b10101, 5'b00001, 5'b00010, 32'h11111111, 32'h22222222,
                         exp_imm, 1'b1, 1'b1, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1,
                         1'b0, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1,
                         1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 32'hAAAAAAAA, 1'b1,
                         1'b1, 1'b0, 1'b1, 1'b1, exp_linkregdst, exp_rd, exp_shamt);
            
            // Deassert EX_Stall and let new data through
            EX_Stall = 0;
            @(negedge clock);
            @(negedge clock);
            
            // Compute new expected values
            compute_expected(ID_SignExtImm, ID_Link, ID_RegDst, exp_imm, exp_rd, exp_shamt, exp_linkregdst);
            
            // Check new values
            check_outputs(5'b01010, 5'b00011, 5'b00100, 32'h33333333, 32'h44444444,
                         exp_imm, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0,
                         1'b1, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0,
                         1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 32'h55555555, 1'b0,
                         1'b0, 1'b1, 1'b0, 1'b0, exp_linkregdst, exp_rd, exp_shamt);
        end
    endtask
    
    // Test scenario 2: ex_stall_with_id_stall
    task test_ex_stall_with_id_stall();
        reg [31:0] exp_imm;
        reg [4:0] exp_rd;
        reg [4:0] exp_shamt;
        reg [1:0] exp_linkregdst;
        begin
            // Reset and load initial values
            apply_reset();
            
            // Set initial inputs
            set_inputs(5'b11001, 5'b00101, 5'b00110, 32'h66666666, 32'h77777777,
                      17'b10000000000000010, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b1,
                      1'b0, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0,
                      1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 32'hBBBBBBBB, 1'b1,
                      1'b0, 1'b1, 1'b1, 1'b0);
            
            // Let data through
            ID_Stall = 0;
            EX_Stall = 0;
            ID_Flush = 0;
            @(negedge clock);
            @(negedge clock);
            
            // Compute expected values
            compute_expected(ID_SignExtImm, ID_Link, ID_RegDst, exp_imm, exp_rd, exp_shamt, exp_linkregdst);
            
            // Check initial load
            check_outputs(5'b11001, 5'b00101, 5'b00110, 32'h66666666, 32'h77777777,
                         exp_imm, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0,
                         1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0,
                         1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 32'hBBBBBBBB, 1'b1,
                         1'b0, 1'b1, 1'b1, 1'b0, exp_linkregdst, exp_rd, exp_shamt);
            
            // Assert both EX_Stall and ID_Stall, change inputs
            EX_Stall = 1;
            ID_Stall = 1;
            set_inputs(5'b00110, 5'b00111, 5'b01000, 32'h88888888, 32'h99999999,
                      17'b01111111111111110, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0,
                      1'b1, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1,
                      1'b0, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 32'hCCCCCCCC, 1'b0,
                      1'b1, 1'b0, 1'b0, 1'b1);
            
            // Wait for clock edge
            @(negedge clock);
            @(negedge clock);
            
            // Check outputs still hold old values
            check_outputs(5'b11001, 5'b00101, 5'b00110, 32'h66666666, 32'h77777777,
                         exp_imm, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0,
                         1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0,
                         1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 32'hBBBBBBBB, 1'b1,
                         1'b0, 1'b1, 1'b1, 1'b0, exp_linkregdst, exp_rd, exp_shamt);
            
            // Deassert both stalls
            EX_Stall = 0;
            ID_Stall = 0;
            @(negedge clock);
            @(negedge clock);
            
            // Compute new expected values
            compute_expected(ID_SignExtImm, ID_Link, ID_RegDst, exp_imm, exp_rd, exp_shamt, exp_linkregdst);
            
            // Check new values
            check_outputs(5'b00110, 5'b00111, 5'b01000, 32'h88888888, 32'h99999999,
                         exp_imm, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1,
                         1'b0, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1,
                         1'b0, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, 32'hCCCCCCCC, 1'b0,
                         1'b1, 1'b0, 1'b0, 1'b1, exp_linkregdst, exp_rd, exp_shamt);
        end
    endtask
    
    // Test scenario 3: ex_stall_with_flush
    task test_ex_stall_with_flush();
        reg [31:0] exp_imm;
        reg [4:0] exp_rd;
        reg [4:0] exp_shamt;
        reg [1:0] exp_linkregdst;
        begin
            // Reset and load initial values
            apply_reset();
            
            // Set initial inputs
            set_inputs(5'b10001, 5'b01001, 5'b01010, 32'hAAAAAAAA, 32'hBBBBBBBB,
                      17'b10000000000000011, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0,
                      1'b1, 1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1,
                      1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b1, 32'hDDDDDDDD, 1'b1,
                      1'b1, 1'b1, 1'b0, 1'b1);
            
            // Let data through
            ID_Stall = 0;
            EX_Stall = 0;
            ID_Flush = 0;
            @(negedge clock);
            @(negedge clock);
            
            // Compute expected values
            compute_expected(ID_SignExtImm, ID_Link, ID_RegDst, exp_imm, exp_rd, exp_shamt, exp_linkregdst);
            
            // Check initial load
            check_outputs(5'b10001, 5'b01001, 5'b01010, 32'hAAAAAAAA, 32'hBBBBBBBB,
                         exp_imm, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1,
                         1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1,
                         1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b1, 32'hDDDDDDDD, 1'b1,
                         1'b1, 1'b1, 1'b0, 1'b1, exp_linkregdst, exp_rd, exp_shamt);
            
            // Assert EX_Stall and ID_Flush, change inputs
            EX_Stall = 1;
            ID_Flush = 1;
            set_inputs(5'b01110, 5'b01011, 5'b01100, 32'hCCCCCCCC, 32'hDDDDDDDD,
                      17'b01111111111111111, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1,
                      1'b0, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0,
                      1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0, 32'hEEEEEEEE, 1'b0,
                      1'b0, 1'b0, 1'b1, 1'b0);
            
            // Wait for clock edge
            @(negedge clock);
            @(negedge clock);
            
            // Check outputs still hold old values (EX_Stall takes precedence)
            check_outputs(5'b10001, 5'b01001, 5'b01010, 32'hAAAAAAAA, 32'hBBBBBBBB,
                         exp_imm, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1,
                         1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1,
                         1'b1, 1'b0, 1'b1, 1'b0, 1'b1, 1'b1, 32'hDDDDDDDD, 1'b1,
                         1'b1, 1'b1, 1'b0, 1'b1, exp_linkregdst, exp_rd, exp_shamt);
            
            // Deassert EX_Stall, keep ID_Flush
            EX_Stall = 0;
            @(negedge clock);
            @(negedge clock);
            
            // Now flush should take effect, outputs should be zeroed
            // EX_Rd and EX_Shamt are combinational from EX_SignExtImm (which is 0 after flush)
            // Compute expected values from zeroed EX_SignExtImm
            compute_expected(17'b0, 1'b0, 1'b0, exp_imm, exp_rd, exp_shamt, exp_linkregdst);
            
            check_outputs(5'b00000, 5'b00000, 5'b00000, 32'h00000000, 32'h00000000,
                         32'h00000000, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                         1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                         1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 32'h00000000, 1'b0,
                         1'b0, 1'b0, 1'b0, 1'b0, exp_linkregdst, exp_rd, exp_shamt);
        end
    endtask
    
    // Test scenario 4: stall_with_changed_operand
    task test_stall_with_changed_operand();
        reg [31:0] exp_imm;
        reg [4:0] exp_rd;
        reg [4:0] exp_shamt;
        reg [1:0] exp_linkregdst;
        begin
            // Reset and load initial values
            apply_reset();
            
            // Set initial inputs
            set_inputs(5'b11111, 5'b01101, 5'b01110, 32'h12345678, 32'h9ABCDEF0,
                      17'b10000000000000100, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1,
                      1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0,
                      1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 32'hFEDCBA98, 1'b1,
                      1'b0, 1'b1, 1'b1, 1'b0);
            
            // Let data through
            ID_Stall = 0;
            EX_Stall = 0;
            ID_Flush = 0;
            @(negedge clock);
            @(negedge clock);
            
            // Compute expected values
            compute_expected(ID_SignExtImm, ID_Link, ID_RegDst, exp_imm, exp_rd, exp_shamt, exp_linkregdst);
            
            // Check initial load
            check_outputs(5'b11111, 5'b01101, 5'b01110, 32'h12345678, 32'h9ABCDEF0,
                         exp_imm, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1,
                         1'b0, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0,
                         1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 32'hFEDCBA98, 1'b1,
                         1'b0, 1'b1, 1'b1, 1'b0, exp_linkregdst, exp_rd, exp_shamt);
            
            // Assert EX_Stall and change only operands
            EX_Stall = 1;
            ID_ReadData1 = 32'h11112222;
            ID_ReadData2 = 32'h33334444;
            ID_RestartPC = 32'h55556666;
            
            // Wait for clock edge
            @(negedge clock);
            @(negedge clock);
            
            // Check outputs still hold old values
            check_outputs(5'b11111, 5'b01101, 5'b01110, 32'h12345678, 32'h9ABCDEF0,
                         exp_imm, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1,
                         1'b0, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0,
                         1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 32'hFEDCBA98, 1'b1,
                         1'b0, 1'b1, 1'b1, 1'b0, exp_linkregdst, exp_rd, exp_shamt);
            
            // Deassert EX_Stall
            EX_Stall = 0;
            @(negedge clock);
            @(negedge clock);
            
            // Check new values with changed operands
            check_outputs(5'b11111, 5'b01101, 5'b01110, 32'h11112222, 32'h33334444,
                         exp_imm, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 1'b1,
                         1'b0, 1'b1, 1'b1, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0,
                         1'b1, 1'b1, 1'b0, 1'b1, 1'b1, 1'b0, 32'h55556666, 1'b1,
                         1'b0, 1'b1, 1'b1, 1'b0, exp_linkregdst, exp_rd, exp_shamt);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Run all test scenarios
        test_ex_stall_active();
        test_ex_stall_with_id_stall();
        test_ex_stall_with_flush();
        test_stall_with_changed_operand();
        
        // All tests passed
        $display("PASS: [REQ_EX_STALL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_EX_STALL] Testbench timeout");
    end

endmodule
