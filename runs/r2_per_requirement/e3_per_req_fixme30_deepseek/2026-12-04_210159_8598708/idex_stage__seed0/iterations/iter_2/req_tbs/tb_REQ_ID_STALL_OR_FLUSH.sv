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
    
    // Test stimulus structure
    typedef struct {
        logic stall;
        logic flush;
        logic [4:0] aluop;
        logic memread;
        logic memwrite;
        logic regwrite;
        logic trap;
        logic ex_canerr;
        logic m_canerr;
        logic wantrs;
        logic needrs;
        logic wantrt;
        logic needrt;
        logic kernelmode;
        logic [31:0] restartpc;
        logic [31:0] readdata1;
        logic [31:0] readdata2;
        logic [16:0] signextimm;
        logic link;
        logic regdst;
        logic alusrcimm;
        logic movn;
        logic movz;
        logic llsc;
        logic membyte;
        logic memhalf;
        logic memsignextend;
        logic left;
        logic right;
        logic memtoreg;
        logic reverseendian;
        logic [4:0] rs;
        logic [4:0] rt;
        logic isbds;
        logic trapcond;
    } stim_t;
    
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
        input stim_t stim;
        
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
        logic [31:0] temp_signext;
        
        begin
            // Set inputs
            ID_Stall = stim.stall;
            ID_Flush = stim.flush;
            EX_Stall = 0;
            reset = 0;
            
            ID_ALUOp = stim.aluop;
            ID_MemRead = stim.memread;
            ID_MemWrite = stim.memwrite;
            ID_RegWrite = stim.regwrite;
            ID_Trap = stim.trap;
            ID_EX_CanErr = stim.ex_canerr;
            ID_M_CanErr = stim.m_canerr;
            ID_WantRsByEX = stim.wantrs;
            ID_NeedRsByEX = stim.needrs;
            ID_WantRtByEX = stim.wantrt;
            ID_NeedRtByEX = stim.needrt;
            ID_KernelMode = stim.kernelmode;
            ID_RestartPC = stim.restartpc;
            ID_ReadData1 = stim.readdata1;
            ID_ReadData2 = stim.readdata2;
            ID_SignExtImm = stim.signextimm;
            ID_Link = stim.link;
            ID_RegDst = stim.regdst;
            ID_ALUSrcImm = stim.alusrcimm;
            ID_Movn = stim.movn;
            ID_Movz = stim.movz;
            ID_LLSC = stim.llsc;
            ID_MemByte = stim.membyte;
            ID_MemHalf = stim.memhalf;
            ID_MemSignExtend = stim.memsignextend;
            ID_Left = stim.left;
            ID_Right = stim.right;
            ID_MemtoReg = stim.memtoreg;
            ID_ReverseEndian = stim.reverseendian;
            ID_Rs = stim.rs;
            ID_Rt = stim.rt;
            ID_IsBDS = stim.isbds;
            ID_TrapCond = stim.trapcond;
            
            // Wait for rising edge
            @(posedge clock);
            #1; // Sample after edge
            
            // Compute expected values
            if (stim.stall || stim.flush) begin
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
                exp_aluop = stim.aluop;
                exp_memread = stim.memread;
                exp_memwrite = stim.memwrite;
                exp_regwrite = stim.regwrite;
                exp_trap = stim.trap;
                exp_ex_canerr = stim.ex_canerr;
                exp_m_canerr = stim.m_canerr;
                exp_wantrs = stim.wantrs;
                exp_needrs = stim.needrs;
                exp_wantrt = stim.wantrt;
                exp_needrt = stim.needrt;
                exp_kernelmode = stim.kernelmode;
            end
            
            // Compute expected sign-extended immediate
            temp_signext = {{15{stim.signextimm[16]}}, stim.signextimm};
            exp_signextimm = temp_signext;
            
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
            if (EX_RestartPC !== stim.restartpc)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] RestartPC mismatch");
            if (EX_ReadData1 !== stim.readdata1)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ReadData1 mismatch");
            if (EX_ReadData2 !== stim.readdata2)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ReadData2 mismatch");
            if (EX_SignExtImm !== exp_signextimm)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] SignExtImm mismatch");
            if (EX_Link !== stim.link)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Link mismatch");
            if (EX_ALUSrcImm !== stim.alusrcimm)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ALUSrcImm mismatch");
            if (EX_Movn !== stim.movn)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Movn mismatch");
            if (EX_Movz !== stim.movz)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Movz mismatch");
            if (EX_LLSC !== stim.llsc)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] LLSC mismatch");
            if (EX_MemByte !== stim.membyte)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemByte mismatch");
            if (EX_MemHalf !== stim.memhalf)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemHalf mismatch");
            if (EX_MemSignExtend !== stim.memsignextend)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemSignExtend mismatch");
            if (EX_Left !== stim.left)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Left mismatch");
            if (EX_Right !== stim.right)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Right mismatch");
            if (EX_MemtoReg !== stim.memtoreg)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemtoReg mismatch");
            if (EX_ReverseEndian !== stim.reverseendian)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ReverseEndian mismatch");
            if (EX_Rs !== stim.rs)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Rs mismatch");
            if (EX_Rt !== stim.rt)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Rt mismatch");
            if (EX_IsBDS !== stim.isbds)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] IsBDS mismatch");
            if (EX_TrapCond !== stim.trapcond)
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] TrapCond mismatch");
            
            // Check derived signals
            if (EX_LinkRegDst !== (stim.link ? 2'b10 : (stim.regdst ? 2'b01 : 2'b00)))
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] LinkRegDst mismatch");
            if (EX_Rd !== stim.signextimm[20:16])
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Rd mismatch");
            if (EX_Shamt !== stim.signextimm[10:6])
                $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Shamt mismatch");
        end
    endtask
    
    // Test sequence
    initial begin
        stim_t stim;
        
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
        stim = '{stall:1, flush:0, aluop:5'b10101, memread:1, memwrite:1, regwrite:1, trap:1, ex_canerr:1, m_canerr:1, wantrs:1, needrs:1, wantrt:1, needrt:1, kernelmode:1, restartpc:32'hDEADBEEF, readdata1:32'h11111111, readdata2:32'h22222222, signextimm:17'h1ABCD, link:1, regdst:1, alusrcimm:1, movn:1, movz:1, llsc:1, membyte:1, memhalf:1, memsignextend:1, left:1, right:1, memtoreg:1, reverseendian:1, rs:5'b01010, rt:5'b10101, isbds:1, trapcond:1};
        check_stall_flush(stim);
        
        // Test 2: id_flush_active
        stim = '{stall:0, flush:1, aluop:5'b01010, memread:0, memwrite:0, regwrite:0, trap:0, ex_canerr:0, m_canerr:0, wantrs:0, needrs:0, wantrt:0, needrt:0, kernelmode:0, restartpc:32'h12345678, readdata1:32'h33333333, readdata2:32'h44444444, signextimm:17'h0FFFF, link:0, regdst:0, alusrcimm:0, movn:0, movz:0, llsc:0, membyte:0, memhalf:0, memsignextend:0, left:0, right:0, memtoreg:0, reverseendian:0, rs:5'b11111, rt:5'b00000, isbds:0, trapcond:0};
        check_stall_flush(stim);
        
        // Test 3: id_stall_with_aluop
        stim = '{stall:1, flush:0, aluop:5'b11111, memread:0, memwrite:0, regwrite:0, trap:0, ex_canerr:0, m_canerr:0, wantrs:0, needrs:0, wantrt:0, needrt:0, kernelmode:0, restartpc:32'h00000000, readdata1:32'h00000000, readdata2:32'h00000000, signextimm:17'h00000, link:0, regdst:0, alusrcimm:0, movn:0, movz:0, llsc:0, membyte:0, memhalf:0, memsignextend:0, left:0, right:0, memtoreg:0, reverseendian:0, rs:5'b00000, rt:5'b00000, isbds:0, trapcond:0};
        check_stall_flush(stim);
        
        // Test 4: id_flush_with_memread
        stim = '{stall:0, flush:1, aluop:5'b00000, memread:1, memwrite:0, regwrite:0, trap:0, ex_canerr:0, m_canerr:0, wantrs:0, needrs:0, wantrt:0, needrt:0, kernelmode:0, restartpc:32'h00000000, readdata1:32'h00000000, readdata2:32'h00000000, signextimm:17'h00000, link:0, regdst:0, alusrcimm:0, movn:0, movz:0, llsc:0, membyte:0, memhalf:0, memsignextend:0, left:0, right:0, memtoreg:0, reverseendian:0, rs:5'b00000, rt:5'b00000, isbds:0, trapcond:0};
        check_stall_flush(stim);
        
        // Test 5: stall_with_register_write
        stim = '{stall:1, flush:0, aluop:5'b00000, memread:0, memwrite:0, regwrite:1, trap:0, ex_canerr:0, m_canerr:0, wantrs:0, needrs:0, wantrt:0, needrt:0, kernelmode:0, restartpc:32'h00000000, readdata1:32'h00000000, readdata2:32'h00000000, signextimm:17'h00000, link:0, regdst:0, alusrcimm:0, movn:0, movz:0, llsc:0, membyte:0, memhalf:0, memsignextend:0, left:0, right:0, memtoreg:0, reverseendian:0, rs:5'b00000, rt:5'b00000, isbds:0, trapcond:0};
        check_stall_flush(stim);
        
        // Test 6: flush_with_memory_write
        stim = '{stall:0, flush:1, aluop:5'b00000, memread:0, memwrite:1, regwrite:0, trap:0, ex_canerr:0, m_canerr:0, wantrs:0, needrs:0, wantrt:0, needrt:0, kernelmode:0, restartpc:32'h00000000, readdata1:32'h00000000, readdata2:32'h00000000, signextimm:17'h00000, link:0, regdst:0, alusrcimm:0, movn:0, movz:0, llsc:0, membyte:0, memhalf:0, memsignextend:0, left:0, right:0, memtoreg:0, reverseendian:0, rs:5'b00000, rt:5'b00000, isbds:0, trapcond:0};
        check_stall_flush(stim);
        
        // Test normal operation (no stall/flush) to ensure signals pass through
        stim = '{stall:0, flush:0, aluop:5'b11001, memread:1, memwrite:1, regwrite:1, trap:1, ex_canerr:1, m_canerr:1, wantrs:1, needrs:1, wantrt:1, needrt:1, kernelmode:1, restartpc:32'hCAFEBABE, readdata1:32'h55555555, readdata2:32'h66666666, signextimm:17'h1FFFF, link:1, regdst:1, alusrcimm:1, movn:1, movz:1, llsc:1, membyte:1, memhalf:1, memsignextend:1, left:1, right:1, memtoreg:1, reverseendian:1, rs:5'b00110, rt:5'b11000, isbds:1, trapcond:1};
        check_stall_flush(stim);
        
        $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
        $finish;
    end
    
endmodule
