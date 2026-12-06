`timescale 1ns/1ps

module tb_REQ_NORMAL_PASS_THROUGH;
    // DUT signals
    reg clock;
    reg reset;
    reg ID_Flush;
    reg ID_Stall;
    reg EX_Stall;
    reg ID_Link;
    reg ID_RegDst;
    reg ID_ALUSrcImm;
    reg [4:0] ID_ALUOp;
    reg ID_Movn;
    reg ID_Movz;
    reg ID_LLSC;
    reg ID_MemRead;
    reg ID_MemWrite;
    reg ID_MemByte;
    reg ID_MemHalf;
    reg ID_MemSignExtend;
    reg ID_Left;
    reg ID_Right;
    reg ID_RegWrite;
    reg ID_MemtoReg;
    reg ID_ReverseEndian;
    reg [4:0] ID_Rs;
    reg [4:0] ID_Rt;
    reg ID_WantRsByEX;
    reg ID_NeedRsByEX;
    reg ID_WantRtByEX;
    reg ID_NeedRtByEX;
    reg ID_KernelMode;
    reg [31:0] ID_RestartPC;
    reg ID_IsBDS;
    reg ID_Trap;
    reg ID_TrapCond;
    reg ID_EX_CanErr;
    reg ID_M_CanErr;
    reg [31:0] ID_ReadData1;
    reg [31:0] ID_ReadData2;
    reg [16:0] ID_SignExtImm;
    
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
    initial clock = 0;
    always #5 clock = ~clock;
    
    // Task to apply stimulus and check outputs
    task check_pass_through;
        input [31:0] test_id;
        input [31:0] data1;
        input [31:0] data2;
        input [16:0] imm;
        input [4:0] rs;
        input [4:0] rt;
        input [4:0] aluop;
        input link;
        input regdst;
        input alusrcimm;
        input movn;
        input movz;
        input llsc;
        input memread;
        input memwrite;
        input membyte;
        input memhalf;
        input memsignextend;
        input left;
        input right;
        input regwrite;
        input memtoreg;
        input reverseendian;
        input wantrs;
        input needrs;
        input wantrt;
        input needrt;
        input kernelmode;
        input [31:0] restartpc;
        input isbds;
        input trap;
        input trapcond;
        input excanerr;
        input mcanerr;
    begin
        // Apply stimulus
        @(negedge clock);
        ID_ReadData1 = data1;
        ID_ReadData2 = data2;
        ID_SignExtImm = imm;
        ID_Rs = rs;
        ID_Rt = rt;
        ID_ALUOp = aluop;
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
        
        // Wait for rising edge and settle
        @(posedge clock);
        #1;
        
        // Check all outputs
        if (EX_ReadData1 !== data1)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ReadData1 mismatch. Expected %h, got %h", test_id, data1, EX_ReadData1);
        if (EX_ReadData2 !== data2)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ReadData2 mismatch. Expected %h, got %h", test_id, data2, EX_ReadData2);
        if (EX_Rs !== rs)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Rs mismatch. Expected %h, got %h", test_id, rs, EX_Rs);
        if (EX_Rt !== rt)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Rt mismatch. Expected %h, got %h", test_id, rt, EX_Rt);
        if (EX_ALUOp !== aluop)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ALUOp mismatch. Expected %h, got %h", test_id, aluop, EX_ALUOp);
        if (EX_Link !== link)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Link mismatch. Expected %b, got %b", test_id, link, EX_Link);
        if (EX_ALUSrcImm !== alusrcimm)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ALUSrcImm mismatch. Expected %b, got %b", test_id, alusrcimm, EX_ALUSrcImm);
        if (EX_Movn !== movn)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Movn mismatch. Expected %b, got %b", test_id, movn, EX_Movn);
        if (EX_Movz !== movz)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Movz mismatch. Expected %b, got %b", test_id, movz, EX_Movz);
        if (EX_LLSC !== llsc)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_LLSC mismatch. Expected %b, got %b", test_id, llsc, EX_LLSC);
        if (EX_MemRead !== memread)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemRead mismatch. Expected %b, got %b", test_id, memread, EX_MemRead);
        if (EX_MemWrite !== memwrite)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemWrite mismatch. Expected %b, got %b", test_id, memwrite, EX_MemWrite);
        if (EX_MemByte !== membyte)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemByte mismatch. Expected %b, got %b", test_id, membyte, EX_MemByte);
        if (EX_MemHalf !== memhalf)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemHalf mismatch. Expected %b, got %b", test_id, memhalf, EX_MemHalf);
        if (EX_MemSignExtend !== memsignextend)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemSignExtend mismatch. Expected %b, got %b", test_id, memsignextend, EX_MemSignExtend);
        if (EX_Left !== left)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Left mismatch. Expected %b, got %b", test_id, left, EX_Left);
        if (EX_Right !== right)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Right mismatch. Expected %b, got %b", test_id, right, EX_Right);
        if (EX_RegWrite !== regwrite)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_RegWrite mismatch. Expected %b, got %b", test_id, regwrite, EX_RegWrite);
        if (EX_MemtoReg !== memtoreg)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_MemtoReg mismatch. Expected %b, got %b", test_id, memtoreg, EX_MemtoReg);
        if (EX_ReverseEndian !== reverseendian)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_ReverseEndian mismatch. Expected %b, got %b", test_id, reverseendian, EX_ReverseEndian);
        if (EX_WantRsByEX !== wantrs)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_WantRsByEX mismatch. Expected %b, got %b", test_id, wantrs, EX_WantRsByEX);
        if (EX_NeedRsByEX !== needrs)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_NeedRsByEX mismatch. Expected %b, got %b", test_id, needrs, EX_NeedRsByEX);
        if (EX_WantRtByEX !== wantrt)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_WantRtByEX mismatch. Expected %b, got %b", test_id, wantrt, EX_WantRtByEX);
        if (EX_NeedRtByEX !== needrt)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_NeedRtByEX mismatch. Expected %b, got %b", test_id, needrt, EX_NeedRtByEX);
        if (EX_KernelMode !== kernelmode)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_KernelMode mismatch. Expected %b, got %b", test_id, kernelmode, EX_KernelMode);
        if (EX_RestartPC !== restartpc)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_RestartPC mismatch. Expected %h, got %h", test_id, restartpc, EX_RestartPC);
        if (EX_IsBDS !== isbds)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_IsBDS mismatch. Expected %b, got %b", test_id, isbds, EX_IsBDS);
        if (EX_Trap !== trap)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Trap mismatch. Expected %b, got %b", test_id, trap, EX_Trap);
        if (EX_TrapCond !== trapcond)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_TrapCond mismatch. Expected %b, got %b", test_id, trapcond, EX_TrapCond);
        if (EX_EX_CanErr !== excanerr)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_EX_CanErr mismatch. Expected %b, got %b", test_id, excanerr, EX_EX_CanErr);
        if (EX_M_CanErr !== mcanerr)
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_M_CanErr mismatch. Expected %b, got %b", test_id, mcanerr, EX_M_CanErr);
        
        // Check sign-extended immediate
        if (imm[16])
            if (EX_SignExtImm !== {15'h7FFF, imm})
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_SignExtImm mismatch. Expected %h, got %h", test_id, {15'h7FFF, imm}, EX_SignExtImm);
        else
            if (EX_SignExtImm !== {15'h0000, imm})
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_SignExtImm mismatch. Expected %h, got %h", test_id, {15'h0000, imm}, EX_SignExtImm);
        
        // Check EX_Rd and EX_Shamt
        if (EX_Rd !== imm[20:16])
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Rd mismatch. Expected %h, got %h", test_id, imm[20:16], EX_Rd);
        if (EX_Shamt !== imm[10:6])
            $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_Shamt mismatch. Expected %h, got %h", test_id, imm[10:6], EX_Shamt);
        
        // Check EX_LinkRegDst
        if (link)
            if (EX_LinkRegDst !== 2'b10)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_LinkRegDst mismatch. Expected 2'b10, got %b", test_id, EX_LinkRegDst);
        else if (regdst)
            if (EX_LinkRegDst !== 2'b01)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_LinkRegDst mismatch. Expected 2'b01, got %b", test_id, EX_LinkRegDst);
        else
            if (EX_LinkRegDst !== 2'b00)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] Test %0d: EX_LinkRegDst mismatch. Expected 2'b00, got %b", test_id, EX_LinkRegDst);
    end
    endtask
    
    // Test sequence
    initial begin
        // Initialize inputs
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_ReadData1 = 0;
        ID_ReadData2 = 0;
        ID_SignExtImm = 0;
        ID_Rs = 0;
        ID_Rt = 0;
        ID_ALUOp = 0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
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
        
        // Reset
        @(negedge clock);
        reset = 1;
        @(posedge clock);
        #1;
        reset = 0;
        
        // Test 1: normal_operation - all zeros
        check_pass_through(1, 32'h00000000, 32'h00000000, 17'h00000, 5'h00, 5'h00, 5'h00, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 32'h00000000, 0, 0, 0, 0, 0);
        
        // Test 2: normal_with_data - random data values
        check_pass_through(2, 32'hDEADBEEF, 32'hCAFEBABE, 17'h1A2B3, 5'h1A, 5'h0B, 5'h0F, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 32'h12345678, 1, 1, 1, 1, 1);
        
        // Test 3: normal_with_control - all control signals set
        check_pass_through(3, 32'hAAAAAAAA, 32'h55555555, 17'h0FFFF, 5'h1F, 5'h1E, 5'h1D, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 32'hFFFFFFFF, 1, 1, 1, 1, 1);
        
        // Test 4: normal_with_data - negative immediate
        check_pass_through(4, 32'h12345678, 32'h9ABCDEF0, 17'h1FFFF, 5'h05, 5'h0A, 5'h02, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 32'h0F0F0F0F, 0, 1, 0, 1, 0);
        
        // Test 5: normal_with_control - mixed signals
        check_pass_through(5, 32'hFEDCBA98, 32'h01234567, 17'h15555, 5'h0C, 5'h0D, 5'h0E, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 32'hABCDEF01, 1, 0, 1, 0, 1);
        
        $display("PASS: [REQ_NORMAL_PASS_THROUGH]");
        $finish;
    end
    
endmodule
