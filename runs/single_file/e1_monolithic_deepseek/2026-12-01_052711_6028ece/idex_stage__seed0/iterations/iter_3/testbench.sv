`timescale 1ns/1ps

module tb_IDEX_Stage;

    // Clock and reset
    reg clock = 0;
    reg reset = 1;
    
    // Control inputs
    reg ID_Flush, ID_Stall, EX_Stall;
    reg ID_Link, ID_RegDst, ID_ALUSrcImm;
    reg [4:0] ID_ALUOp;
    reg ID_Movn, ID_Movz, ID_LLSC;
    reg ID_MemRead, ID_MemWrite, ID_MemByte, ID_MemHalf;
    reg ID_MemSignExtend, ID_Left, ID_Right;
    reg ID_RegWrite, ID_MemtoReg, ID_ReverseEndian;
    reg [4:0] ID_Rs, ID_Rt;
    reg ID_WantRsByEX, ID_NeedRsByEX, ID_WantRtByEX, ID_NeedRtByEX;
    reg ID_KernelMode;
    reg [31:0] ID_RestartPC;
    reg ID_IsBDS, ID_Trap, ID_TrapCond;
    reg ID_EX_CanErr, ID_M_CanErr;
    reg [31:0] ID_ReadData1, ID_ReadData2;
    reg [16:0] ID_SignExtImm;
    
    // Outputs
    wire EX_Link;
    wire [1:0] EX_LinkRegDst;
    wire EX_ALUSrcImm;
    wire [4:0] EX_ALUOp;
    wire EX_Movn, EX_Movz, EX_LLSC;
    wire EX_MemRead, EX_MemWrite, EX_MemByte, EX_MemHalf;
    wire EX_MemSignExtend, EX_Left, EX_Right;
    wire EX_RegWrite, EX_MemtoReg, EX_ReverseEndian;
    wire [4:0] EX_Rs, EX_Rt;
    wire EX_WantRsByEX, EX_NeedRsByEX, EX_WantRtByEX, EX_NeedRtByEX;
    wire EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire EX_IsBDS, EX_Trap, EX_TrapCond;
    wire EX_EX_CanErr, EX_M_CanErr;
    wire [31:0] EX_ReadData1, EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0] EX_Rd, EX_Shamt;
    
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
    
    // Test variables
    integer test_count = 0;
    
    // Task to apply stimulus and check outputs
    task apply_and_check;
        input [31:0] test_data1;
        input [31:0] test_data2;
        input [16:0] test_imm;
        input [4:0] test_rs;
        input [4:0] test_rt;
        input test_link;
        input test_regdst;
        input test_alusrc;
        input [4:0] test_aluop;
        input test_movn;
        input test_movz;
        input test_llsc;
        input test_memread;
        input test_memwrite;
        input test_membyte;
        input test_memhalf;
        input test_memsignext;
        input test_left;
        input test_right;
        input test_regwrite;
        input test_memtoreg;
        input test_rev_endian;
        input test_want_rs;
        input test_need_rs;
        input test_want_rt;
        input test_need_rt;
        input test_kernel;
        input [31:0] test_restart_pc;
        input test_isbds;
        input test_trap;
        input test_trapcond;
        input test_ex_canerr;
        input test_m_canerr;
        input test_flush;
        input test_id_stall;
        input test_ex_stall;
    begin
        // Apply inputs
        ID_ReadData1 = test_data1;
        ID_ReadData2 = test_data2;
        ID_SignExtImm = test_imm;
        ID_Rs = test_rs;
        ID_Rt = test_rt;
        ID_Link = test_link;
        ID_RegDst = test_regdst;
        ID_ALUSrcImm = test_alusrc;
        ID_ALUOp = test_aluop;
        ID_Movn = test_movn;
        ID_Movz = test_movz;
        ID_LLSC = test_llsc;
        ID_MemRead = test_memread;
        ID_MemWrite = test_memwrite;
        ID_MemByte = test_membyte;
        ID_MemHalf = test_memhalf;
        ID_MemSignExtend = test_memsignext;
        ID_Left = test_left;
        ID_Right = test_right;
        ID_RegWrite = test_regwrite;
        ID_MemtoReg = test_memtoreg;
        ID_ReverseEndian = test_rev_endian;
        ID_WantRsByEX = test_want_rs;
        ID_NeedRsByEX = test_need_rs;
        ID_WantRtByEX = test_want_rt;
        ID_NeedRtByEX = test_need_rt;
        ID_KernelMode = test_kernel;
        ID_RestartPC = test_restart_pc;
        ID_IsBDS = test_isbds;
        ID_Trap = test_trap;
        ID_TrapCond = test_trapcond;
        ID_EX_CanErr = test_ex_canerr;
        ID_M_CanErr = test_m_canerr;
        ID_Flush = test_flush;
        ID_Stall = test_id_stall;
        EX_Stall = test_ex_stall;
        
        // Wait for clock edge
        @(posedge clock);
        #1; // Small delay for outputs to settle
        
        // Check outputs
        if (test_ex_stall) begin
            // EX_Stall: outputs should hold previous values
            // This case is handled by test_ex_stall task
        end else if (test_flush || test_id_stall) begin
            // Flush or ID_Stall: outputs should be zeroed
            if (EX_Link !== 0) $fatal(1, "FAIL: EX_Link not zeroed on flush/stall");
            if (EX_ALUSrcImm !== 0) $fatal(1, "FAIL: EX_ALUSrcImm not zeroed");
            if (EX_ALUOp !== 0) $fatal(1, "FAIL: EX_ALUOp not zeroed");
            if (EX_Movn !== 0) $fatal(1, "FAIL: EX_Movn not zeroed");
            if (EX_Movz !== 0) $fatal(1, "FAIL: EX_Movz not zeroed");
            if (EX_LLSC !== 0) $fatal(1, "FAIL: EX_LLSC not zeroed");
            if (EX_MemRead !== 0) $fatal(1, "FAIL: EX_MemRead not zeroed");
            if (EX_MemWrite !== 0) $fatal(1, "FAIL: EX_MemWrite not zeroed");
            if (EX_MemByte !== 0) $fatal(1, "FAIL: EX_MemByte not zeroed");
            if (EX_MemHalf !== 0) $fatal(1, "FAIL: EX_MemHalf not zeroed");
            if (EX_MemSignExtend !== 0) $fatal(1, "FAIL: EX_MemSignExtend not zeroed");
            if (EX_Left !== 0) $fatal(1, "FAIL: EX_Left not zeroed");
            if (EX_Right !== 0) $fatal(1, "FAIL: EX_Right not zeroed");
            if (EX_RegWrite !== 0) $fatal(1, "FAIL: EX_RegWrite not zeroed");
            if (EX_MemtoReg !== 0) $fatal(1, "FAIL: EX_MemtoReg not zeroed");
            if (EX_ReverseEndian !== 0) $fatal(1, "FAIL: EX_ReverseEndian not zeroed");
            if (EX_Rs !== 0) $fatal(1, "FAIL: EX_Rs not zeroed");
            if (EX_Rt !== 0) $fatal(1, "FAIL: EX_Rt not zeroed");
            if (EX_WantRsByEX !== 0) $fatal(1, "FAIL: EX_WantRsByEX not zeroed");
            if (EX_NeedRsByEX !== 0) $fatal(1, "FAIL: EX_NeedRsByEX not zeroed");
            if (EX_WantRtByEX !== 0) $fatal(1, "FAIL: EX_WantRtByEX not zeroed");
            if (EX_NeedRtByEX !== 0) $fatal(1, "FAIL: EX_NeedRtByEX not zeroed");
            if (EX_KernelMode !== 0) $fatal(1, "FAIL: EX_KernelMode not zeroed");
            if (EX_RestartPC !== 0) $fatal(1, "FAIL: EX_RestartPC not zeroed");
            if (EX_IsBDS !== 0) $fatal(1, "FAIL: EX_IsBDS not zeroed");
            if (EX_Trap !== 0) $fatal(1, "FAIL: EX_Trap not zeroed");
            if (EX_TrapCond !== 0) $fatal(1, "FAIL: EX_TrapCond not zeroed");
            if (EX_EX_CanErr !== 0) $fatal(1, "FAIL: EX_EX_CanErr not zeroed");
            if (EX_M_CanErr !== 0) $fatal(1, "FAIL: EX_M_CanErr not zeroed");
            if (EX_ReadData1 !== 0) $fatal(1, "FAIL: EX_ReadData1 not zeroed");
            if (EX_ReadData2 !== 0) $fatal(1, "FAIL: EX_ReadData2 not zeroed");
            if (EX_SignExtImm !== 0) $fatal(1, "FAIL: EX_SignExtImm not zeroed");
        end else begin
            // Normal operation
            if (EX_Link !== test_link) $fatal(1, "FAIL: EX_Link mismatch");
            if (EX_ALUSrcImm !== test_alusrc) $fatal(1, "FAIL: EX_ALUSrcImm mismatch");
            if (EX_ALUOp !== test_aluop) $fatal(1, "FAIL: EX_ALUOp mismatch");
            if (EX_Movn !== test_movn) $fatal(1, "FAIL: EX_Movn mismatch");
            if (EX_Movz !== test_movz) $fatal(1, "FAIL: EX_Movz mismatch");
            if (EX_LLSC !== test_llsc) $fatal(1, "FAIL: EX_LLSC mismatch");
            if (EX_MemRead !== test_memread) $fatal(1, "FAIL: EX_MemRead mismatch");
            if (EX_MemWrite !== test_memwrite) $fatal(1, "FAIL: EX_MemWrite mismatch");
            if (EX_MemByte !== test_membyte) $fatal(1, "FAIL: EX_MemByte mismatch");
            if (EX_MemHalf !== test_memhalf) $fatal(1, "FAIL: EX_MemHalf mismatch");
            if (EX_MemSignExtend !== test_memsignext) $fatal(1, "FAIL: EX_MemSignExtend mismatch");
            if (EX_Left !== test_left) $fatal(1, "FAIL: EX_Left mismatch");
            if (EX_Right !== test_right) $fatal(1, "FAIL: EX_Right mismatch");
            if (EX_RegWrite !== test_regwrite) $fatal(1, "FAIL: EX_RegWrite mismatch");
            if (EX_MemtoReg !== test_memtoreg) $fatal(1, "FAIL: EX_MemtoReg mismatch");
            if (EX_ReverseEndian !== test_rev_endian) $fatal(1, "FAIL: EX_ReverseEndian mismatch");
            if (EX_Rs !== test_rs) $fatal(1, "FAIL: EX_Rs mismatch");
            if (EX_Rt !== test_rt) $fatal(1, "FAIL: EX_Rt mismatch");
            if (EX_WantRsByEX !== test_want_rs) $fatal(1, "FAIL: EX_WantRsByEX mismatch");
            if (EX_NeedRsByEX !== test_need_rs) $fatal(1, "FAIL: EX_NeedRsByEX mismatch");
            if (EX_WantRtByEX !== test_want_rt) $fatal(1, "FAIL: EX_WantRtByEX mismatch");
            if (EX_NeedRtByEX !== test_need_rt) $fatal(1, "FAIL: EX_NeedRtByEX mismatch");
            if (EX_KernelMode !== test_kernel) $fatal(1, "FAIL: EX_KernelMode mismatch");
            if (EX_RestartPC !== test_restart_pc) $fatal(1, "FAIL: EX_RestartPC mismatch");
            if (EX_IsBDS !== test_isbds) $fatal(1, "FAIL: EX_IsBDS mismatch");
            if (EX_Trap !== test_trap) $fatal(1, "FAIL: EX_Trap mismatch");
            if (EX_TrapCond !== test_trapcond) $fatal(1, "FAIL: EX_TrapCond mismatch");
            if (EX_EX_CanErr !== test_ex_canerr) $fatal(1, "FAIL: EX_EX_CanErr mismatch");
            if (EX_M_CanErr !== test_m_canerr) $fatal(1, "FAIL: EX_M_CanErr mismatch");
            if (EX_ReadData1 !== test_data1) $fatal(1, "FAIL: EX_ReadData1 mismatch");
            if (EX_ReadData2 !== test_data2) $fatal(1, "FAIL: EX_ReadData2 mismatch");
            
            // Check sign extension
            if (test_imm[16]) begin
                if (EX_SignExtImm !== {15'h7FFF, test_imm}) $fatal(1, "FAIL: Sign extension negative mismatch");
            end else begin
                if (EX_SignExtImm !== {15'h0000, test_imm}) $fatal(1, "FAIL: Sign extension positive mismatch");
            end
            
            // Check EX_Rd and EX_Shamt
            if (EX_Rd !== test_imm[20:16]) $fatal(1, "FAIL: EX_Rd mismatch");
            if (EX_Shamt !== test_imm[10:6]) $fatal(1, "FAIL: EX_Shamt mismatch");
            
            // Check EX_LinkRegDst
            if (test_link) begin
                if (EX_LinkRegDst !== 2'b10) $fatal(1, "FAIL: EX_LinkRegDst link case mismatch");
            end else if (test_regdst) begin
                if (EX_LinkRegDst !== 2'b01) $fatal(1, "FAIL: EX_LinkRegDst rd case mismatch");
            end else begin
                if (EX_LinkRegDst !== 2'b00) $fatal(1, "FAIL: EX_LinkRegDst rt case mismatch");
            end
        end
        
        test_count = test_count + 1;
    end
    endtask
    
    // Task to test EX_Stall behavior
    task test_ex_stall;
        input [31:0] prev_data1;
        input [31:0] prev_data2;
        input [16:0] prev_imm;
        input [4:0] prev_rs;
        input [4:0] prev_rt;
        input prev_link;
        input prev_regdst;
        input prev_alusrc;
        input [4:0] prev_aluop;
        input prev_movn;
        input prev_movz;
        input prev_llsc;
        input prev_memread;
        input prev_memwrite;
        input prev_membyte;
        input prev_memhalf;
        input prev_memsignext;
        input prev_left;
        input prev_right;
        input prev_regwrite;
        input prev_memtoreg;
        input prev_rev_endian;
        input prev_want_rs;
        input prev_need_rs;
        input prev_want_rt;
        input prev_need_rt;
        input prev_kernel;
        input [31:0] prev_restart_pc;
        input prev_isbds;
        input prev_trap;
        input prev_trapcond;
        input prev_ex_canerr;
        input prev_m_canerr;
        input test_flush;
        input test_id_stall;
        input test_ex_stall;
    begin
        // Apply EX_Stall with new inputs
        ID_ReadData1 = 32'hDEADBEEF;
        ID_ReadData2 = 32'hCAFEBABE;
        ID_SignExtImm = 17'h1FFFF;
        ID_Rs = 5'b11111;
        ID_Rt = 5'b00000;
        ID_Link = 1;
        ID_RegDst = 1;
        ID_ALUSrcImm = 1;
        ID_ALUOp = 5'b10101;
        ID_Movn = 1;
        ID_Movz = 1;
        ID_LLSC = 1;
        ID_MemRead = 1;
        ID_MemWrite = 1;
        ID_MemByte = 1;
        ID_MemHalf = 1;
        ID_MemSignExtend = 1;
        ID_Left = 1;
        ID_Right = 1;
        ID_RegWrite = 1;
        ID_MemtoReg = 1;
        ID_ReverseEndian = 1;
        ID_WantRsByEX = 1;
        ID_NeedRsByEX = 1;
        ID_WantRtByEX = 1;
        ID_NeedRtByEX = 1;
        ID_KernelMode = 1;
        ID_RestartPC = 32'hFFFFFFFF;
        ID_IsBDS = 1;
        ID_Trap = 1;
        ID_TrapCond = 1;
        ID_EX_CanErr = 1;
        ID_M_CanErr = 1;
        ID_Flush = test_flush;
        ID_Stall = test_id_stall;
        EX_Stall = test_ex_stall;
        
        @(posedge clock);
        #1;
        
        // Check that outputs hold previous values
        if (EX_Link !== prev_link) $fatal(1, "FAIL: EX_Stall EX_Link not held");
        if (EX_ALUSrcImm !== prev_alusrc) $fatal(1, "FAIL: EX_Stall EX_ALUSrcImm not held");
        if (EX_ALUOp !== prev_aluop) $fatal(1, "FAIL: EX_Stall EX_ALUOp not held");
        if (EX_Movn !== prev_movn) $fatal(1, "FAIL: EX_Stall EX_Movn not held");
        if (EX_Movz !== prev_movz) $fatal(1, "FAIL: EX_Stall EX_Movz not held");
        if (EX_LLSC !== prev_llsc) $fatal(1, "FAIL: EX_Stall EX_LLSC not held");
        if (EX_MemRead !== prev_memread) $fatal(1, "FAIL: EX_Stall EX_MemRead not held");
        if (EX_MemWrite !== prev_memwrite) $fatal(1, "FAIL: EX_Stall EX_MemWrite not held");
        if (EX_MemByte !== prev_membyte) $fatal(1, "FAIL: EX_Stall EX_MemByte not held");
        if (EX_MemHalf !== prev_memhalf) $fatal(1, "FAIL: EX_Stall EX_MemHalf not held");
        if (EX_MemSignExtend !== prev_memsignext) $fatal(1, "FAIL: EX_Stall EX_MemSignExtend not held");
        if (EX_Left !== prev_left) $fatal(1, "FAIL: EX_Stall EX_Left not held");
        if (EX_Right !== prev_right) $fatal(1, "FAIL: EX_Stall EX_Right not held");
        if (EX_RegWrite !== prev_regwrite) $fatal(1, "FAIL: EX_Stall EX_RegWrite not held");
        if (EX_MemtoReg !== prev_memtoreg) $fatal(1, "FAIL: EX_Stall EX_MemtoReg not held");
        if (EX_ReverseEndian !== prev_rev_endian) $fatal(1, "FAIL: EX_Stall EX_ReverseEndian not held");
        if (EX_Rs !== prev_rs) $fatal(1, "FAIL: EX_Stall EX_Rs not held");
        if (EX_Rt !== prev_rt) $fatal(1, "FAIL: EX_Stall EX_Rt not held");
        if (EX_WantRsByEX !== prev_want_rs) $fatal(1, "FAIL: EX_Stall EX_WantRsByEX not held");
        if (EX_NeedRsByEX !== prev_need_rs) $fatal(1, "FAIL: EX_Stall EX_NeedRsByEX not held");
        if (EX_WantRtByEX !== prev_want_rt) $fatal(1, "FAIL: EX_Stall EX_WantRtByEX not held");
        if (EX_NeedRtByEX !== prev_need_rt) $fatal(1, "FAIL: EX_Stall EX_NeedRtByEX not held");
        if (EX_KernelMode !== prev_kernel) $fatal(1, "FAIL: EX_Stall EX_KernelMode not held");
        if (EX_RestartPC !== prev_restart_pc) $fatal(1, "FAIL: EX_Stall EX_RestartPC not held");
        if (EX_IsBDS !== prev_isbds) $fatal(1, "FAIL: EX_Stall EX_IsBDS not held");
        if (EX_Trap !== prev_trap) $fatal(1, "FAIL: EX_Stall EX_Trap not held");
        if (EX_TrapCond !== prev_trapcond) $fatal(1, "FAIL: EX_Stall EX_TrapCond not held");
        if (EX_EX_CanErr !== prev_ex_canerr) $fatal(1, "FAIL: EX_Stall EX_EX_CanErr not held");
        if (EX_M_CanErr !== prev_m_canerr) $fatal(1, "FAIL: EX_Stall EX_M_CanErr not held");
        if (EX_ReadData1 !== prev_data1) $fatal(1, "FAIL: EX_Stall EX_ReadData1 not held");
        if (EX_ReadData2 !== prev_data2) $fatal(1, "FAIL: EX_Stall EX_ReadData2 not held");
        if (EX_SignExtImm !== {15'h0000, prev_imm}) $fatal(1, "FAIL: EX_Stall EX_SignExtImm not held");
        
        test_count = test_count + 1;
    end
    endtask
    
    // Initial block to run tests
    initial begin
        // Initialize inputs
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 0;
        ID_Movn = 0;
        ID_Movz = 0;
        ID_LLSC = 0;
        ID_MemRead = 0;
        ID_MemWrite = 0;
        ID_MemByte = 0;
        ID_MemHalf = 0;
        ID_MemSignExtend = 0;
        ID_Left = 0;
        ID_Right = 0;
        ID_RegWrite = 0;
        ID_MemtoReg = 0;
        ID_ReverseEndian = 0;
        ID_Rs = 0;
        ID_Rt = 0;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 0;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 0;
        ID_ReadData2 = 0;
        ID_SignExtImm = 0;
        
        // Test 1: Reset behavior
        @(posedge clock);
        #1;
        if (EX_Link !== 0) $fatal(1, "FAIL: Reset EX_Link not zero");
        if (EX_ALUSrcImm !== 0) $fatal(1, "FAIL: Reset EX_ALUSrcImm not zero");
        if (EX_ALUOp !== 0) $fatal(1, "FAIL: Reset EX_ALUOp not zero");
        if (EX_Movn !== 0) $fatal(1, "FAIL: Reset EX_Movn not zero");
        if (EX_Movz !== 0) $fatal(1, "FAIL: Reset EX_Movz not zero");
        if (EX_LLSC !== 0) $fatal(1, "FAIL: Reset EX_LLSC not zero");
        if (EX_MemRead !== 0) $fatal(1, "FAIL: Reset EX_MemRead not zero");
        if (EX_MemWrite !== 0) $fatal(1, "FAIL: Reset EX_MemWrite not zero");
        if (EX_MemByte !== 0) $fatal(1, "FAIL: Reset EX_MemByte not zero");
        if (EX_MemHalf !== 0) $fatal(1, "FAIL: Reset EX_MemHalf not zero");
        if (EX_MemSignExtend !== 0) $fatal(1, "FAIL: Reset EX_MemSignExtend not zero");
        if (EX_Left !== 0) $fatal(1, "FAIL: Reset EX_Left not zero");
        if (EX_Right !== 0) $fatal(1, "FAIL: Reset EX_Right not zero");
        if (EX_RegWrite !== 0) $fatal(1, "FAIL: Reset EX_RegWrite not zero");
        if (EX_MemtoReg !== 0) $fatal(1, "FAIL: Reset EX_MemtoReg not zero");
        if (EX_ReverseEndian !== 0) $fatal(1, "FAIL: Reset EX_ReverseEndian not zero");
        if (EX_Rs !== 0) $fatal(1, "FAIL: Reset EX_Rs not zero");
        if (EX_Rt !== 0) $fatal(1, "FAIL: Reset EX_Rt not zero");
        if (EX_WantRsByEX !== 0) $fatal(1, "FAIL: Reset EX_WantRsByEX not zero");
        if (EX_NeedRsByEX !== 0) $fatal(1, "FAIL: Reset EX_NeedRsByEX not zero");
        if (EX_WantRtByEX !== 0) $fatal(1, "FAIL: Reset EX_WantRtByEX not zero");
        if (EX_NeedRtByEX !== 0) $fatal(1, "FAIL: Reset EX_NeedRtByEX not zero");
        if (EX_KernelMode !== 0) $fatal(1, "FAIL: Reset EX_KernelMode not zero");
        if (EX_RestartPC !== 0) $fatal(1, "FAIL: Reset EX_RestartPC not zero");
        if (EX_IsBDS !== 0) $fatal(1, "FAIL: Reset EX_IsBDS not zero");
        if (EX_Trap !== 0) $fatal(1, "FAIL: Reset EX_Trap not zero");
        if (EX_TrapCond !== 0) $fatal(1, "FAIL: Reset EX_TrapCond not zero");
        if (EX_EX_CanErr !== 0) $fatal(1, "FAIL: Reset EX_EX_CanErr not zero");
        if (EX_M_CanErr !== 0) $fatal(1, "FAIL: Reset EX_M_CanErr not zero");
        if (EX_ReadData1 !== 0) $fatal(1, "FAIL: Reset EX_ReadData1 not zero");
        if (EX_ReadData2 !== 0) $fatal(1, "FAIL: Reset EX_ReadData2 not zero");
        if (EX_SignExtImm !== 0) $fatal(1, "FAIL: Reset EX_SignExtImm not zero");
        if (EX_LinkRegDst !== 0) $fatal(1, "FAIL: Reset EX_LinkRegDst not zero");
        if (EX_Rd !== 0) $fatal(1, "FAIL: Reset EX_Rd not zero");
        if (EX_Shamt !== 0) $fatal(1, "FAIL: Reset EX_Shamt not zero");
        test_count = test_count + 1;
        
        // Release reset
        reset = 0;
        
        // Test 2: Normal operation with positive immediate
        apply_and_check(
            32'h12345678, 32'h9ABCDEF0, 17'h0ABCD, 5'b00001, 5'b00010,
            0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
            0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
            0, 0, 0
        );
        
        // Test 3: Normal operation with negative immediate
        apply_and_check(
            32'hDEADBEEF, 32'hCAFEBABE, 17'h1FFFF, 5'b11111, 5'b00000,
            1, 1, 1, 5'b10101, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
            1, 1, 1, 1, 1, 32'hFFFFFFFF, 1, 1, 1, 1, 1,
            0, 0, 0
        );
        
        // Test 4: EX_Stall behavior (hold previous values)
        test_ex_stall(
            32'hDEADBEEF, 32'hCAFEBABE, 17'h1FFFF, 5'b11111, 5'b00000,
            1, 1, 1, 5'b10101, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
            1, 1, 1, 1, 1, 32'hFFFFFFFF, 1, 1, 1, 1, 1,
            0, 0, 1
        );
        
        // Test 5: ID_Stall behavior (zero outputs)
        apply_and_check(
            32'h11111111, 32'h22222222, 17'h0AAAA, 5'b00101, 5'b00110,
            0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
            0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
            0, 1, 0
        );
        
        // Test 6: Flush behavior (zero outputs)
        apply_and_check(
            32'h33333333, 32'h44444444, 17'h0BBBB, 5'b01001, 5'b01010,
            1, 1, 1, 5'b11111, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
            1, 1, 1, 1, 1, 32'hAAAAAAAA, 1, 1, 1, 1, 1,
            1, 0, 0
        );
        
        // Test 7: Normal operation after flush
        apply_and_check(
            32'h55555555, 32'h66666666, 17'h0CCCC, 5'b01101, 5'b01110,
            0, 1, 0, 5'b01010, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1,
            0, 1, 0, 1, 0, 32'h12345678, 0, 1, 0, 1, 0,
            0, 0, 0
        );
        
        // Test 8: Link operation with RegDst
        apply_and_check(
            32'h77777777, 32'h88888888, 17'h0DDDD, 5'b10001, 5'b10010,
            1, 1, 0, 5'b01111, 0, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0,
            1, 0, 1, 0, 1, 32'h87654321, 1, 0, 1, 0, 1,
            0, 0, 0
        );
        
        // Test 9: Link operation without RegDst
        apply_and_check(
            32'h99999999, 32'hAAAAAAAA, 17'h0EEEE, 5'b10101, 5'b10110,
            1, 0, 1, 5'b10000, 1, 0, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1,
            0, 1, 0, 1, 0, 32'h11111111, 0, 1, 0, 1, 0,
            0, 0, 0
        );
        
        // Test 10: Non-link, non-RegDst (rt destination)
        apply_and_check(
            32'hBBBBBBBB, 32'hCCCCCCCC, 17'h0FFFF, 5'b11001, 5'b11010,
            0, 0, 0, 5'b00001, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
            0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
            0, 0, 0
        );
        
        // Test 11: Non-link, RegDst (rd destination)
        apply_and_check(
            32'hDDDDDDDD, 32'hEEEEEEEE, 17'h01111, 5'b11101, 5'b11110,
            0, 1, 1, 5'b00111, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
            1, 1, 1, 1, 1, 32'h22222222, 1, 1, 1, 1, 1,
            0, 0, 0
        );
        
        // Test 12: EX_Stall after normal operation
        test_ex_stall(
            32'hDDDDDDDD, 32'hEEEEEEEE, 17'h01111, 5'b11101, 5'b11110,
            0, 1, 1, 5'b00111, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
            1, 1, 1, 1, 1, 32'h22222222, 1, 1, 1, 1, 1,
            0, 0, 1
        );
        
        // Test 13: Reset during operation
        reset = 1;
        @(posedge clock);
        #1;
        if (EX_Link !== 0) $fatal(1, "FAIL: Reset during operation EX_Link not zero");
        if (EX_ReadData1 !== 0) $fatal(1, "FAIL: Reset during operation EX_ReadData1 not zero");
        if (EX_SignExtImm !== 0) $fatal(1, "FAIL: Reset during operation EX_SignExtImm not zero");
        test_count = test_count + 1;
        reset = 0;
        
        // Test 14: Normal operation after reset
        apply_and_check(
            32'h12345678, 32'h9ABCDEF0, 17'h0ABCD, 5'b00001, 5'b00010,
            0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
            0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
            0, 0, 0
        );
        
        // Test 15: All ones inputs
        apply_and_check(
            32'hFFFFFFFF, 32'hFFFFFFFF, 17'h1FFFF, 5'b11111, 5'b11111,
            1, 1, 1, 5'b11111, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
            1, 1, 1, 1, 1, 32'hFFFFFFFF, 1, 1, 1, 1, 1,
            0, 0, 0
        );
        
        // Test 16: All zeros inputs
        apply_and_check(
            32'h00000000, 32'h00000000, 17'h00000, 5'b00000, 5'b00000,
            0, 0, 0, 5'b00000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
            0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0,
            0, 0, 0
        );
        
        // Test 17: EX_Stall with all ones previous
        test_ex_stall(
            32'hFFFFFFFF, 32'hFFFFFFFF, 17'h1FFFF, 5'b11111, 5'b11111,
            1, 1, 1, 5'b11111, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
            1, 1, 1, 1, 1, 32'hFFFFFFFF, 1, 1, 1, 1, 1,
            0, 0, 1
        );
        
        // Test 18: ID_Stall with all ones inputs
        apply_and_check(
            32'hFFFFFFFF, 32'hFFFFFFFF, 17'h1FFFF, 5'b11111, 5'b11111,
            1, 1, 1, 5'b11111, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
            1, 1, 1, 1, 1, 32'hFFFFFFFF, 1, 1, 1, 1, 1,
            0, 1, 0
        );
        
        // Test 19: Flush with all ones inputs
        apply_and_check(
            32'hFFFFFFFF, 32'hFFFFFFFF, 17'h1FFFF, 5'b11111, 5'b11111,
            1, 1, 1, 5'b11111, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
            1, 1, 1, 1, 1, 32'hFFFFFFFF, 1, 1, 1, 1, 1,
            1, 0, 0
        );
        
        // Test 20: Normal operation after all tests
        apply_and_check(
            32'h13579BDF, 32'h2468ACE0, 17'h0F0F0, 5'b00101, 5'b01010,
            0, 1, 0, 5'b01100, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1,
            0, 1, 0, 1, 0, 32'h0F0F0F0F, 0, 1, 0, 1, 0,
            0, 0, 0
        );
        
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
