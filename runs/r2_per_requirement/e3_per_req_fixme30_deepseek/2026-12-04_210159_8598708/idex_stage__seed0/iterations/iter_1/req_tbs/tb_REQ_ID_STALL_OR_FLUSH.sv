`timescale 1ns/1ps

module tb_REQ_ID_STALL_OR_FLUSH;
    // DUT signals
    logic clock;
    logic reset;
    logic ID_Flush;
    logic ID_Stall;
    logic EX_Stall;
    logic ID_Link;
    logic ID_RegDst;
    logic ID_ALUSrcImm;
    logic [4:0] ID_ALUOp;
    logic ID_Movn;
    logic ID_Movz;
    logic ID_LLSC;
    logic ID_MemRead;
    logic ID_MemWrite;
    logic ID_MemByte;
    logic ID_MemHalf;
    logic ID_MemSignExtend;
    logic ID_Left;
    logic ID_Right;
    logic ID_RegWrite;
    logic ID_MemtoReg;
    logic ID_ReverseEndian;
    logic [4:0] ID_Rs;
    logic [4:0] ID_Rt;
    logic ID_WantRsByEX;
    logic ID_NeedRsByEX;
    logic ID_WantRtByEX;
    logic ID_NeedRtByEX;
    logic ID_KernelMode;
    logic [31:0] ID_RestartPC;
    logic ID_IsBDS;
    logic ID_Trap;
    logic ID_TrapCond;
    logic ID_EX_CanErr;
    logic ID_M_CanErr;
    logic [31:0] ID_ReadData1;
    logic [31:0] ID_ReadData2;
    logic [16:0] ID_SignExtImm;
    
    logic EX_Link;
    logic [1:0] EX_LinkRegDst;
    logic EX_ALUSrcImm;
    logic [4:0] EX_ALUOp;
    logic EX_Movn;
    logic EX_Movz;
    logic EX_LLSC;
    logic EX_MemRead;
    logic EX_MemWrite;
    logic EX_MemByte;
    logic EX_MemHalf;
    logic EX_MemSignExtend;
    logic EX_Left;
    logic EX_Right;
    logic EX_RegWrite;
    logic EX_MemtoReg;
    logic EX_ReverseEndian;
    logic [4:0] EX_Rs;
    logic [4:0] EX_Rt;
    logic EX_WantRsByEX;
    logic EX_NeedRsByEX;
    logic EX_WantRtByEX;
    logic EX_NeedRtByEX;
    logic EX_KernelMode;
    logic [31:0] EX_RestartPC;
    logic EX_IsBDS;
    logic EX_Trap;
    logic EX_TrapCond;
    logic EX_EX_CanErr;
    logic EX_M_CanErr;
    logic [31:0] EX_ReadData1;
    logic [31:0] EX_ReadData2;
    logic [31:0] EX_SignExtImm;
    logic [4:0] EX_Rd;
    logic [4:0] EX_Shamt;
    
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
    initial clock = 0;
    always #5 clock = ~clock;
    
    // Task to apply stimulus and check
    task check_stall_flush;
        input logic stall;
        input logic flush;
        input logic [4:0] aluop;
        input logic memread;
        input logic memwrite;
        input logic regwrite;
        input logic trap;
        input logic ex_canerr;
        input logic m_canerr;
        input logic wantrs;
        input logic needrs;
        input logic wantrt;
        input logic needrt;
        input logic kernelmode;
        input logic [31:0] restartpc;
        input logic [31:0] readdata1;
        input logic [31:0] readdata2;
        input logic [16:0] signextimm;
        input logic link;
        input logic regdst;
        input logic alusrcimm;
        input logic movn;
        input logic movz;
        input logic llsc;
        input logic membyte;
        input logic memhalf;
        input logic memsignextend;
        input logic left;
        input logic right;
        input logic memtoreg;
        input logic reverseendian;
        input logic [4:0] rs;
        input logic [4:0] rt;
        input logic isbds;
        input logic trapcond;
        
        // Expected values
        logic [4:0] exp_aluop;
        logic exp_memread;
        logic exp_memwrite;
        logic exp_regwrite;
        logic exp_trap;
        logic exp_ex_canerr;
        logic exp_m_canerr;
        logic exp_wantrs;
        logic exp_needrs;
        logic exp_wantrt;
        logic exp_needrt;
        logic exp_kernelmode;
        logic [31:0] exp_signextimm;
        
        begin
            // Set inputs
            ID_Stall = stall;
            ID_Flush = flush;
            EX_Stall = 0;
            reset = 0;
            
            ID_ALUOp = aluop;
            ID_MemRead = memread;
            ID_MemWrite = memwrite;
            ID_RegWrite = regwrite;
            ID_Trap = trap;
            ID_EX_CanErr = ex_canerr;
            ID_M_CanErr = m_canerr;
            ID_WantRsByEX = wantrs;
            ID_NeedRsByEX = needrs;
            ID_WantRtByEX = wantrt;
            ID_NeedRtByEX = needrt;
            ID_KernelMode = kernelmode;
            ID_RestartPC = restartpc;
            ID_ReadData1 = readdata1;
            ID_ReadData2 = readdata2;
            ID_SignExtImm = signextimm;
            ID_Link = link;
            ID_RegDst = regdst;
            ID_ALUSrcImm = alusrcimm;
            ID_Movn = movn;
            ID_Movz = movz;
            ID_LLSC = llsc;
            ID_MemByte = membyte;
            ID_MemHalf = memhalf;
            ID_MemSignExtend = memsignextend;
            ID_Left = left;
            ID_Right = right;
            ID_MemtoReg = memtoreg;
            ID_ReverseEndian = reverseendian;
            ID_Rs = rs;
            ID_Rt = rt;
            ID_IsBDS = isbds;
            ID_TrapCond = trapcond;
            
            // Wait for rising edge
            @(posedge clock);
            #1; // Sample after edge
            
            // Compute expected values
            if (stall || flush) begin
                exp_aluop = 5'b0;
                exp_memread = 0;
                exp_memwrite = 0;
                exp_regwrite = 0;
                exp_trap = 0;
                exp_ex_canerr = 0;
                exp_m_canerr = 0;
                exp_wantrs = 0;
                exp_needrs = 0;
                exp_wantrt = 0;
                exp_needrt = 0;
                exp_kernelmode = 0;
            end else begin
                exp_aluop = aluop;
                exp_memread = memread;
                exp_memwrite = memwrite;
                exp_regwrite = regwrite;
                exp_trap = trap;
                exp_ex_canerr = ex_canerr;
                exp_m_canerr = m_canerr;
                exp_wantrs = wantrs;
                exp_needrs = needrs;
                exp_wantrt = wantrt;
                exp_needrt = needrt;
                exp_kernelmode = kernelmode;
            end
            
            // Compute expected sign-extended immediate
            exp_signextimm = {{15{signextimm[16]}}, signextimm};
            
            // Check cleared signals
            if (EX_ALUOp !== exp_aluop)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ALUOp mismatch. Expected %0d, got %0d", exp_aluop, EX_ALUOp);
            if (EX_MemRead !== exp_memread)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemRead mismatch");
            if (EX_MemWrite !== exp_memwrite)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemWrite mismatch");
            if (EX_RegWrite !== exp_regwrite)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] RegWrite mismatch");
            if (EX_Trap !== exp_trap)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Trap mismatch");
            if (EX_EX_CanErr !== exp_ex_canerr)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_CanErr mismatch");
            if (EX_M_CanErr !== exp_m_canerr)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] M_CanErr mismatch");
            if (EX_WantRsByEX !== exp_wantrs)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] WantRsByEX mismatch");
            if (EX_NeedRsByEX !== exp_needrs)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] NeedRsByEX mismatch");
            if (EX_WantRtByEX !== exp_wantrt)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] WantRtByEX mismatch");
            if (EX_NeedRtByEX !== exp_needrt)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] NeedRtByEX mismatch");
            if (EX_KernelMode !== exp_kernelmode)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] KernelMode mismatch");
            
            // Check non-cleared signals
            if (EX_RestartPC !== restartpc)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] RestartPC mismatch");
            if (EX_ReadData1 !== readdata1)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ReadData1 mismatch");
            if (EX_ReadData2 !== readdata2)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ReadData2 mismatch");
            if (EX_SignExtImm !== exp_signextimm)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] SignExtImm mismatch");
            if (EX_Link !== link)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Link mismatch");
            if (EX_ALUSrcImm !== alusrcimm)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ALUSrcImm mismatch");
            if (EX_Movn !== movn)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Movn mismatch");
            if (EX_Movz !== movz)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Movz mismatch");
            if (EX_LLSC !== llsc)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] LLSC mismatch");
            if (EX_MemByte !== membyte)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemByte mismatch");
            if (EX_MemHalf !== memhalf)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemHalf mismatch");
            if (EX_MemSignExtend !== memsignextend)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemSignExtend mismatch");
            if (EX_Left !== left)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Left mismatch");
            if (EX_Right !== right)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Right mismatch");
            if (EX_MemtoReg !== memtoreg)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemtoReg mismatch");
            if (EX_ReverseEndian !== reverseendian)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ReverseEndian mismatch");
            if (EX_Rs !== rs)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Rs mismatch");
            if (EX_Rt !== rt)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Rt mismatch");
            if (EX_IsBDS !== isbds)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] IsBDS mismatch");
            if (EX_TrapCond !== trapcond)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] TrapCond mismatch");
            
            // Check derived signals
            if (EX_LinkRegDst !== (link ? 2'b10 : (regdst ? 2'b01 : 2'b00)))
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] LinkRegDst mismatch");
            if (EX_Rd !== signextimm[20:16])
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Rd mismatch");
            if (EX_Shamt !== signextimm[10:6])
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Shamt mismatch");
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize
        reset = 1;
        ID_Stall = 0;
        ID_Flush = 0;
        EX_Stall = 0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 5'b0;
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
        ID_Rs = 5'b0;
        ID_Rt = 5'b0;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 32'b0;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 32'b0;
        ID_ReadData2 = 32'b0;
        ID_SignExtImm = 17'b0;
        
        // Reset
        @(posedge clock);
        #1;
        if (EX_ALUOp !== 5'b0 || EX_MemRead !== 0 || EX_MemWrite !== 0 || EX_RegWrite !== 0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Reset values not cleared");
        reset = 0;
        
        // Test 1: id_stall_active
        check_stall_flush(1, 0, 5'b10101, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                         32'hDEADBEEF, 32'h11111111, 32'h22222222, 17'h1ABCD,
                         1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                         5'b01010, 5'b10101, 1, 1);
        
        // Test 2: id_flush_active
        check_stall_flush(0, 1, 5'b01010, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                         32'h12345678, 32'h33333333, 32'h44444444, 17'h0FFFF,
                         0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                         5'b11111, 5'b00000, 0, 0);
        
        // Test 3: id_stall_with_aluop
        check_stall_flush(1, 0, 5'b11111, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                         32'h00000000, 32'h00000000, 32'h00000000, 17'h00000,
                         0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                         5'b00000, 5'b00000, 0, 0);
        
        // Test 4: id_flush_with_memread
        check_stall_flush(0, 1, 5'b00000, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                         32'h00000000, 32'h00000000, 32'h00000000, 17'h00000,
                         0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                         5'b00000, 5'b00000, 0, 0);
        
        // Test 5: stall_with_register_write
        check_stall_flush(1, 0, 5'b00000, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0,
                         32'h00000000, 32'h00000000, 32'h00000000, 17'h00000,
                         0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                         5'b00000, 5'b00000, 0, 0);
        
        // Test 6: flush_with_memory_write
        check_stall_flush(0, 1, 5'b00000, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                         32'h00000000, 32'h00000000, 32'h00000000, 17'h00000,
                         0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                         5'b00000, 5'b00000, 0, 0);
        
        // Test normal operation (no stall/flush) to ensure signals pass through
        check_stall_flush(0, 0, 5'b11001, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                         32'hCAFEBABE, 32'h55555555, 32'h66666666, 17'h1FFFF,
                         1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                         5'b00110, 5'b11000, 1, 1);
        
        $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
        $finish;
    end
    
endmodule
