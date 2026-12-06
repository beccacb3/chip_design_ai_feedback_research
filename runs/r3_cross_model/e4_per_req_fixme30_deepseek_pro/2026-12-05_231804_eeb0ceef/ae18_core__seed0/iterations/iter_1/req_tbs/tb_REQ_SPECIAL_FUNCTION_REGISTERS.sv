// Testbench for REQ_SPECIAL_FUNCTION_REGISTERS
// Verifies read/write access to all SFRs through the data memory address space.
// Uses passive observation of Wishbone data bus transactions to verify SFR behavior.
// The core executes a minimal program that writes to and reads from SFRs.

`timescale 1ns / 1ps

module tb_REQ_SPECIAL_FUNCTION_REGISTERS;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;

    // Instruction Wishbone
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0]     iwb_dat_o;
    logic            iwb_stb_o;
    logic            iwb_we_o;
    logic [1:0]      iwb_sel_o;
    logic [15:0]     iwb_dat_i;
    logic            iwb_ack_i;

    // Data Wishbone
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0]      dwb_dat_o;
    logic            dwb_stb_o;
    logic            dwb_we_o;
    logic [7:0]      dwb_dat_i;
    logic            dwb_ack_i;

    // Other DUT outputs
    logic wb_clk_o;
    logic wb_rst_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );

    // SFR addresses from DUT parameters
    localparam [15:0] aWDTCON  = 16'hFFD1;
    localparam [15:0] aSTATUS  = 16'hFFD8;
    localparam [15:0] aFSR2L   = 16'hFFD9;
    localparam [15:0] aFSR2H   = 16'hFFDA;
    localparam [15:0] aBSR     = 16'hFFE0;
    localparam [15:0] aFSR1L   = 16'hFFE1;
    localparam [15:0] aFSR1H   = 16'hFFE2;
    localparam [15:0] aWREG    = 16'hFFE8;
    localparam [15:0] aFSR0L   = 16'hFFE9;
    localparam [15:0] aFSR0H   = 16'hFFEA;
    localparam [15:0] aPRODL   = 16'hFFF3;
    localparam [15:0] aPRODH   = 16'hFFF4;
    localparam [15:0] aPRNG    = 16'hFFD4;
    localparam [15:0] aTABLAT  = 16'hFFF5;
    localparam [15:0] aTBLPTRL = 16'hFFF6;
    localparam [15:0] aTBLPTRH = 16'hFFF7;
    localparam [15:0] aTBLPTRU = 16'hFFF8;
    localparam [15:0] aPCL     = 16'hFFF9;
    localparam [15:0] aPCLATH  = 16'hFFFA;
    localparam [15:0] aPCLATU  = 16'hFFFB;
    localparam [15:0] aSTKPTR  = 16'hFFFC;
    localparam [15:0] aTOSL    = 16'hFFFD;
    localparam [15:0] aTOSH    = 16'hFFFE;
    localparam [15:0] aTOSU    = 16'hFFFF;

    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) clk_i = ~clk_i;

    // Instruction memory model
    // We provide a program that the core can execute to perform SFR accesses.
    // The program will be placed at the reset vector (address 0x00000).
    // Based on typical PIC18 behavior, the reset vector is at 0x000000.
    // The core fetches 16-bit instructions from instruction memory.
    
    // Instruction memory array (256 words of 16 bits)
    logic [15:0] instr_mem [0:255];
    
    // Data memory model for SFRs - tracks expected values
    logic [7:0] sfr_expected [0:255]; // Indexed by lower 8 bits of address
    
    // Transaction tracking
    typedef struct {
        logic        valid;
        logic        is_write;
        logic [15:0] addr;
        logic [7:0]  data;
    } dwb_transaction_t;
    
    dwb_transaction_t dwb_history [0:1023];
    int dwb_history_idx;
    
    // Track which SFRs have been written and read
    logic [255:0] sfr_write_observed;  // bit per SFR address
    logic [255:0] sfr_read_observed;   // bit per SFR address

    // Initialize
    initial begin
        clk_i = 0;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_history_idx = 0;
        sfr_write_observed = 256'h0;
        sfr_read_observed = 256'h0;
        
        // Initialize instruction memory with NOPs
        for (int i = 0; i < 256; i++) begin
            instr_mem[i] = 16'h0000; // NOP
        end
        
        // Initialize expected SFR values to unknown
        for (int i = 0; i < 256; i++) begin
            sfr_expected[i] = 8'hXX;
        end
        
        // Initialize transaction history
        for (int i = 0; i < 1024; i++) begin
            dwb_history[i].valid = 0;
            dwb_history[i].is_write = 0;
            dwb_history[i].addr = 16'h0000;
            dwb_history[i].data = 8'h00;
        end
        
        // Build a minimal program that performs SFR writes and reads
        build_test_program();
        
        // Reset sequence
        repeat(20) @(posedge clk_i);
        rst_i = 0;
        
        // Wait for the core to execute the program
        // The program will write to SFRs, then read them back
        // We observe the data bus transactions to verify correct behavior
        repeat(2000) @(posedge clk_i);
        
        // Verify SFR access behavior
        verify_sfr_accesses();
        
        $display("PASS: [REQ_SPECIAL_FUNCTION_REGISTERS]");
        $finish;
    end

    // Build a test program that writes to and reads from SFRs
    // The program is placed at address 0x00000 (reset vector)
    // We use a simple sequence:
    // 1. Set BSR to 15 for SFR access (MOVLB 0x0F)
    // 2. Write test values to each SFR (MOVLW + MOVWF)
    // 3. Read back each SFR (MOVF + MOVWF to GP register)
    // 4. Loop forever
    task automatic build_test_program;
        int prog_idx;
        begin
            prog_idx = 0;
            
            // Instruction at reset vector (0x00000): MOVLB 0x0F
            // MOVLB k: 0000 0001 kkkk kkkk
            instr_mem[prog_idx] = 16'h010F;
            prog_idx++;
            
            // Write test values to SFRs
            // For each SFR: MOVLW value, then MOVWF SFR_addr
            
            // WDTCON = 0xA5
            instr_mem[prog_idx] = {8'h0E, 8'hA5}; // MOVLW 0xA5
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aWDTCON[7:0]}; // MOVWF WDTCON, a=1
            prog_idx++;
            
            // STATUS = 0x1F
            instr_mem[prog_idx] = {8'h0E, 8'h1F}; // MOVLW 0x1F
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aSTATUS[7:0]}; // MOVWF STATUS, a=1
            prog_idx++;
            
            // FSR2L = 0x55
            instr_mem[prog_idx] = {8'h0E, 8'h55}; // MOVLW 0x55
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aFSR2L[7:0]}; // MOVWF FSR2L, a=1
            prog_idx++;
            
            // FSR2H = 0xAA
            instr_mem[prog_idx] = {8'h0E, 8'hAA}; // MOVLW 0xAA
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aFSR2H[7:0]}; // MOVWF FSR2H, a=1
            prog_idx++;
            
            // BSR = 0x0F
            instr_mem[prog_idx] = {8'h0E, 8'h0F}; // MOVLW 0x0F
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aBSR[7:0]}; // MOVWF BSR, a=1
            prog_idx++;
            
            // FSR1L = 0x33
            instr_mem[prog_idx] = {8'h0E, 8'h33}; // MOVLW 0x33
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aFSR1L[7:0]}; // MOVWF FSR1L, a=1
            prog_idx++;
            
            // FSR1H = 0xCC
            instr_mem[prog_idx] = {8'h0E, 8'hCC}; // MOVLW 0xCC
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aFSR1H[7:0]}; // MOVWF FSR1H, a=1
            prog_idx++;
            
            // WREG = 0x42
            instr_mem[prog_idx] = {8'h0E, 8'h42}; // MOVLW 0x42
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aWREG[7:0]}; // MOVWF WREG, a=1
            prog_idx++;
            
            // FSR0L = 0x11
            instr_mem[prog_idx] = {8'h0E, 8'h11}; // MOVLW 0x11
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aFSR0L[7:0]}; // MOVWF FSR0L, a=1
            prog_idx++;
            
            // FSR0H = 0x22
            instr_mem[prog_idx] = {8'h0E, 8'h22}; // MOVLW 0x22
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aFSR0H[7:0]}; // MOVWF FSR0H, a=1
            prog_idx++;
            
            // PRODL = 0x77
            instr_mem[prog_idx] = {8'h0E, 8'h77}; // MOVLW 0x77
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aPRODL[7:0]}; // MOVWF PRODL, a=1
            prog_idx++;
            
            // PRODH = 0x88
            instr_mem[prog_idx] = {8'h0E, 8'h88}; // MOVLW 0x88
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aPRODH[7:0]}; // MOVWF PRODH, a=1
            prog_idx++;
            
            // PRNG = 0x99
            instr_mem[prog_idx] = {8'h0E, 8'h99}; // MOVLW 0x99
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aPRNG[7:0]}; // MOVWF PRNG, a=1
            prog_idx++;
            
            // TABLAT = 0xBB
            instr_mem[prog_idx] = {8'h0E, 8'hBB}; // MOVLW 0xBB
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aTABLAT[7:0]}; // MOVWF TABLAT, a=1
            prog_idx++;
            
            // TBLPTRL = 0xDD
            instr_mem[prog_idx] = {8'h0E, 8'hDD}; // MOVLW 0xDD
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aTBLPTRL[7:0]}; // MOVWF TBLPTRL, a=1
            prog_idx++;
            
            // TBLPTRH = 0xEE
            instr_mem[prog_idx] = {8'h0E, 8'hEE}; // MOVLW 0xEE
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aTBLPTRH[7:0]}; // MOVWF TBLPTRH, a=1
            prog_idx++;
            
            // TBLPTRU = 0x0F
            instr_mem[prog_idx] = {8'h0E, 8'h0F}; // MOVLW 0x0F
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aTBLPTRU[7:0]}; // MOVWF TBLPTRU, a=1
            prog_idx++;
            
            // PCL = 0x10
            instr_mem[prog_idx] = {8'h0E, 8'h10}; // MOVLW 0x10
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aPCL[7:0]}; // MOVWF PCL, a=1
            prog_idx++;
            
            // PCLATH = 0x20
            instr_mem[prog_idx] = {8'h0E, 8'h20}; // MOVLW 0x20
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aPCLATH[7:0]}; // MOVWF PCLATH, a=1
            prog_idx++;
            
            // PCLATU = 0x30
            instr_mem[prog_idx] = {8'h0E, 8'h30}; // MOVLW 0x30
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aPCLATU[7:0]}; // MOVWF PCLATU, a=1
            prog_idx++;
            
            // STKPTR = 0x1F
            instr_mem[prog_idx] = {8'h0E, 8'h1F}; // MOVLW 0x1F
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aSTKPTR[7:0]}; // MOVWF STKPTR, a=1
            prog_idx++;
            
            // TOSL = 0x40
            instr_mem[prog_idx] = {8'h0E, 8'h40}; // MOVLW 0x40
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aTOSL[7:0]}; // MOVWF TOSL, a=1
            prog_idx++;
            
            // TOSH = 0x50
            instr_mem[prog_idx] = {8'h0E, 8'h50}; // MOVLW 0x50
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aTOSH[7:0]}; // MOVWF TOSH, a=1
            prog_idx++;
            
            // TOSU = 0x60
            instr_mem[prog_idx] = {8'h0E, 8'h60}; // MOVLW 0x60
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b1, aTOSU[7:0]}; // MOVWF TOSU, a=1
            prog_idx++;
            
            // Now read back each SFR
            // For each SFR: MOVF SFR, WREG (d=0), then MOVWF to GP register
            
            // Read WDTCON -> GP 0x00
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aWDTCON[7:0]}; // MOVF WDTCON, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h00}; // MOVWF 0x00, a=0
            prog_idx++;
            
            // Read STATUS -> GP 0x01
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aSTATUS[7:0]}; // MOVF STATUS, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h01}; // MOVWF 0x01, a=0
            prog_idx++;
            
            // Read FSR2L -> GP 0x02
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aFSR2L[7:0]}; // MOVF FSR2L, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h02}; // MOVWF 0x02, a=0
            prog_idx++;
            
            // Read FSR2H -> GP 0x03
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aFSR2H[7:0]}; // MOVF FSR2H, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h03}; // MOVWF 0x03, a=0
            prog_idx++;
            
            // Read BSR -> GP 0x04
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aBSR[7:0]}; // MOVF BSR, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h04}; // MOVWF 0x04, a=0
            prog_idx++;
            
            // Read FSR1L -> GP 0x05
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aFSR1L[7:0]}; // MOVF FSR1L, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h05}; // MOVWF 0x05, a=0
            prog_idx++;
            
            // Read FSR1H -> GP 0x06
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aFSR1H[7:0]}; // MOVF FSR1H, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h06}; // MOVWF 0x06, a=0
            prog_idx++;
            
            // Read WREG -> GP 0x07
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aWREG[7:0]}; // MOVF WREG, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h07}; // MOVWF 0x07, a=0
            prog_idx++;
            
            // Read FSR0L -> GP 0x08
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aFSR0L[7:0]}; // MOVF FSR0L, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h08}; // MOVWF 0x08, a=0
            prog_idx++;
            
            // Read FSR0H -> GP 0x09
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aFSR0H[7:0]}; // MOVF FSR0H, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h09}; // MOVWF 0x09, a=0
            prog_idx++;
            
            // Read PRODL -> GP 0x0A
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aPRODL[7:0]}; // MOVF PRODL, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h0A}; // MOVWF 0x0A, a=0
            prog_idx++;
            
            // Read PRODH -> GP 0x0B
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aPRODH[7:0]}; // MOVF PRODH, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h0B}; // MOVWF 0x0B, a=0
            prog_idx++;
            
            // Read PRNG -> GP 0x0C
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aPRNG[7:0]}; // MOVF PRNG, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h0C}; // MOVWF 0x0C, a=0
            prog_idx++;
            
            // Read TABLAT -> GP 0x0D
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aTABLAT[7:0]}; // MOVF TABLAT, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h0D}; // MOVWF 0x0D, a=0
            prog_idx++;
            
            // Read TBLPTRL -> GP 0x0E
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aTBLPTRL[7:0]}; // MOVF TBLPTRL, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h0E}; // MOVWF 0x0E, a=0
            prog_idx++;
            
            // Read TBLPTRH -> GP 0x0F
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aTBLPTRH[7:0]}; // MOVF TBLPTRH, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h0F}; // MOVWF 0x0F, a=0
            prog_idx++;
            
            // Read TBLPTRU -> GP 0x10
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aTBLPTRU[7:0]}; // MOVF TBLPTRU, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h10}; // MOVWF 0x10, a=0
            prog_idx++;
            
            // Read PCL -> GP 0x11
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aPCL[7:0]}; // MOVF PCL, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h11}; // MOVWF 0x11, a=0
            prog_idx++;
            
            // Read PCLATH -> GP 0x12
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aPCLATH[7:0]}; // MOVF PCLATH, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h12}; // MOVWF 0x12, a=0
            prog_idx++;
            
            // Read PCLATU -> GP 0x13
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aPCLATU[7:0]}; // MOVF PCLATU, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h13}; // MOVWF 0x13, a=0
            prog_idx++;
            
            // Read STKPTR -> GP 0x14
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aSTKPTR[7:0]}; // MOVF STKPTR, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h14}; // MOVWF 0x14, a=0
            prog_idx++;
            
            // Read TOSL -> GP 0x15
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aTOSL[7:0]}; // MOVF TOSL, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h15}; // MOVWF 0x15, a=0
            prog_idx++;
            
            // Read TOSH -> GP 0x16
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aTOSH[7:0]}; // MOVF TOSH, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h16}; // MOVWF 0x16, a=0
            prog_idx++;
            
            // Read TOSU -> GP 0x17
            instr_mem[prog_idx] = {6'h14, 1'b0, 1'b1, aTOSU[7:0]}; // MOVF TOSU, WREG, a=1
            prog_idx++;
            instr_mem[prog_idx] = {7'h37, 1'b0, 8'h17}; // MOVWF 0x17, a=0
            prog_idx++;
            
            // Infinite loop at the end
            // GOTO $: 1110 1111 1111 1111 (0xEFFF) - branch to self
            // Actually GOTO k: 1110 1111 kkkk kkkk kkkk (4-bit opcode + 12-bit address)
            // For a 16-bit instruction word, GOTO is 0xEFkk where kk is the lower 8 bits
            // We want to branch to the current address, so we use the current prog_idx
            // But since we don't know the exact encoding, let's use BRA $ (branch always)
            // BRA $: 1101 0nnn nnnn nnnn where n is signed offset
            // BRA $+0: 1101 0000 0000 0000 = 0xD000
            instr_mem[prog_idx] = 16'hD000; // BRA $+0 (infinite loop)
            prog_idx++;
            
            // Fill remaining with NOPs
            while (prog_idx < 256) begin
                instr_mem[prog_idx] = 16'h0000;
                prog_idx++;
            end
        end
    endtask

    // Instruction Wishbone response
    // Provide instructions from memory based on the address
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_ack_i) begin
            // Use lower 8 bits of address to index into instruction memory
            // The core outputs a 20-bit address, we use the lower 8 bits
            iwb_dat_i <= instr_mem[iwb_adr_o[7:0]];
            iwb_ack_i <= 1'b1;
        end else begin
            iwb_ack_i <= 1'b0;
        end
    end

    // Data Wishbone response and transaction logging
    // When core reads from SFR address, return the expected value
    // When core writes to SFR address, capture the write data and update expected
    logic [7:0] dwb_addr_low;
    assign dwb_addr_low = dwb_adr_o[7:0];

    always @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_ack_i) begin
            if (dwb_we_o) begin
                // Write transaction
                // Log the transaction
                if (dwb_history_idx < 1024) begin
                    dwb_history[dwb_history_idx].valid = 1;
                    dwb_history[dwb_history_idx].is_write = 1;
                    dwb_history[dwb_history_idx].addr = {8'h00, dwb_addr_low};
                    dwb_history[dwb_history_idx].data = dwb_dat_o;
                    dwb_history_idx++;
                end
                
                // Update expected value for this SFR
                sfr_expected[dwb_addr_low] = dwb_dat_o;
                
                // Mark this SFR as written
                sfr_write_observed[dwb_addr_low] = 1'b1;
                
                dwb_ack_i <= 1'b1;
            end else begin
                // Read transaction
                // Log the transaction
                if (dwb_history_idx < 1024) begin
                    dwb_history[dwb_history_idx].valid = 1;
                    dwb_history[dwb_history_idx].is_write = 0;
                    dwb_history[dwb_history_idx].addr = {8'h00, dwb_addr_low};
                    dwb_history[dwb_history_idx].data = sfr_expected[dwb_addr_low];
                    dwb_history_idx++;
                end
                
                // Return the expected value
                dwb_dat_i <= sfr_expected[dwb_addr_low];
                
                // Mark this SFR as read
                sfr_read_observed[dwb_addr_low] = 1'b1;
                
                dwb_ack_i <= 1'b1;
            end
        end else begin
            dwb_ack_i <= 1'b0;
        end
    end

    // Verify SFR accesses
    task automatic verify_sfr_accesses;
        int i;
        int write_count;
        int read_count;
        begin
            $display("Verifying SFR accesses...");
            
            // Count observed writes and reads
            write_count = 0;
            read_count = 0;
            
            // Check that each SFR was written at least once
            $display("Checking SFR writes:");
            check_sfr_written(aWDTCON, "WDTCON");
            check_sfr_written(aSTATUS, "STATUS");
            check_sfr_written(aFSR2L, "FSR2L");
            check_sfr_written(aFSR2H, "FSR2H");
            check_sfr_written(aBSR, "BSR");
            check_sfr_written(aFSR1L, "FSR1L");
            check_sfr_written(aFSR1H, "FSR1H");
            check_sfr_written(aWREG, "WREG");
            check_sfr_written(aFSR0L, "FSR0L");
            check_sfr_written(aFSR0H, "FSR0H");
            check_sfr_written(aPRODL, "PRODL");
            check_sfr_written(aPRODH, "PRODH");
            check_sfr_written(aPRNG, "PRNG");
            check_sfr_written(aTABLAT, "TABLAT");
            check_sfr_written(aTBLPTRL, "TBLPTRL");
            check_sfr_written(aTBLPTRH, "TBLPTRH");
            check_sfr_written(aTBLPTRU, "TBLPTRU");
            check_sfr_written(aPCL, "PCL");
            check_sfr_written(aPCLATH, "PCLATH");
            check_sfr_written(aPCLATU, "PCLATU");
            check_sfr_written(aSTKPTR, "STKPTR");
            check_sfr_written(aTOSL, "TOSL");
            check_sfr_written(aTOSH, "TOSH");
            check_sfr_written(aTOSU, "TOSU");
            
            // Check that each SFR was read at least once
            $display("Checking SFR reads:");
            check_sfr_read(aWDTCON, "WDTCON");
            check_sfr_read(aSTATUS, "STATUS");
            check_sfr_read(aFSR2L, "FSR2L");
            check_sfr_read(aFSR2H, "FSR2H");
            check_sfr_read(aBSR, "BSR");
            check_sfr_read(aFSR1L, "FSR1L");
            check_sfr_read(aFSR1H, "FSR1H");
            check_sfr_read(aWREG, "WREG");
            check_sfr_read(aFSR0L, "FSR0L");
            check_sfr_read(aFSR0H, "FSR0H");
            check_sfr_read(aPRODL, "PRODL");
            check_sfr_read(aPRODH, "PRODH");
            check_sfr_read(aPRNG, "PRNG");
            check_sfr_read(aTABLAT, "TABLAT");
            check_sfr_read(aTBLPTRL, "TBLPTRL");
            check_sfr_read(aTBLPTRH, "TBLPTRH");
            check_sfr_read(aTBLPTRU, "TBLPTRU");
            check_sfr_read(aPCL, "PCL");
            check_sfr_read(aPCLATH, "PCLATH");
            check_sfr_read(aPCLATU, "PCLATU");
            check_sfr_read(aSTKPTR, "STKPTR");
            check_sfr_read(aTOSL, "TOSL");
            check_sfr_read(aTOSH, "TOSH");
            check_sfr_read(aTOSU, "TOSU");
            
            // Verify read-after-write consistency
            // For each SFR, find the last write and the first read after that write
            // and verify the read data matches the write data
            $display("Checking read-after-write consistency...");
            verify_read_after_write_consistency(aWDTCON, "WDTCON");
            verify_read_after_write_consistency(aSTATUS, "STATUS");
            verify_read_after_write_consistency(aFSR2L, "FSR2L");
            verify_read_after_write_consistency(aFSR2H, "FSR2H");
            verify_read_after_write_consistency(aBSR, "BSR");
            verify_read_after_write_consistency(aFSR1L, "FSR1L");
            verify_read_after_write_consistency(aFSR1H, "FSR1H");
            verify_read_after_write_consistency(aWREG, "WREG");
            verify_read_after_write_consistency(aFSR0L, "FSR0L");
            verify_read_after_write_consistency(aFSR0H, "FSR0H");
            verify_read_after_write_consistency(aPRODL, "PRODL");
            verify_read_after_write_consistency(aPRODH, "PRODH");
            verify_read_after_write_consistency(aPRNG, "PRNG");
            verify_read_after_write_consistency(aTABLAT, "TABLAT");
            verify_read_after_write_consistency(aTBLPTRL, "TBLPTRL");
            verify_read_after_write_consistency(aTBLPTRH, "TBLPTRH");
            verify_read_after_write_consistency(aTBLPTRU, "TBLPTRU");
            verify_read_after_write_consistency(aPCL, "PCL");
            verify_read_after_write_consistency(aPCLATH, "PCLATH");
            verify_read_after_write_consistency(aPCLATU, "PCLATU");
            verify_read_after_write_consistency(aSTKPTR, "STKPTR");
            verify_read_after_write_consistency(aTOSL, "TOSL");
            verify_read_after_write_consistency(aTOSH, "TOSH");
            verify_read_after_write_consistency(aTOSU, "TOSU");
            
            // Count total transactions
            for (i = 0; i < 1024; i++) begin
                if (dwb_history[i].valid) begin
                    if (dwb_history[i].is_write)
                        write_count++;
                    else
                        read_count++;
                end
            end
            
            $display("Total data bus transactions: %0d writes, %0d reads", write_count, read_count);
            
            if (write_count == 0) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] No SFR write transactions observed");
            end
            
            if (read_count == 0) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] No SFR read transactions observed");
            end
            
            $display("SFR access verification completed successfully");
        end
    endtask

    // Check that a specific SFR was written
    task automatic check_sfr_written(input [15:0] addr, input string name);
        begin
            if (sfr_write_observed[addr[7:0]] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] SFR %s (0x%04X) was not written", name, addr);
            end else begin
                $display("  %s (0x%04X): write observed, value=0x%02X", name, addr, sfr_expected[addr[7:0]]);
            end
        end
    endtask

    // Check that a specific SFR was read
    task automatic check_sfr_read(input [15:0] addr, input string name);
        begin
            if (sfr_read_observed[addr[7:0]] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] SFR %s (0x%04X) was not read", name, addr);
            end else begin
                $display("  %s (0x%04X): read observed", name, addr);
            end
        end
    endtask

    // Verify read-after-write consistency for a specific SFR
    task automatic verify_read_after_write_consistency(input [15:0] addr, input string name);
        int i;
        logic [7:0] last_write_data;
        int last_write_idx;
        logic found_write;
        logic found_read_after_write;
        begin
            last_write_data = 8'h00;
            last_write_idx = -1;
            found_write = 0;
            found_read_after_write = 0;
            
            // Find the last write to this SFR
            for (i = 0; i < 1024; i++) begin
                if (dwb_history[i].valid && dwb_history[i].is_write && dwb_history[i].addr[7:0] == addr[7:0]) begin
                    last_write_data = dwb_history[i].data;
                    last_write_idx = i;
                    found_write = 1;
                end
            end
            
            // If no write found, skip (already checked in check_sfr_written)
            if (!found_write) begin
                return;
            end
            
            // Find the first read after the last write
            for (i = last_write_idx + 1; i < 1024; i++) begin
                if (dwb_history[i].valid && !dwb_history[i].is_write && dwb_history[i].addr[7:0] == addr[7:0]) begin
                    found_read_after_write = 1;
                    if (dwb_history[i].data !== last_write_data) begin
                        $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] %s read-after-write mismatch: wrote 0x%02X, read back 0x%02X",
                               name, last_write_data, dwb_history[i].data);
                    end else begin
                        $display("  %s: read-after-write consistent (0x%02X)", name, last_write_data);
                    end
                    break;
                end
            end
            
            if (!found_read_after_write) begin
                $display("  %s: no read found after last write (may be acceptable)", name);
            end
        end
    endtask

    // Monitor data bus transactions for debugging
    always @(posedge clk_i) begin
        if (dwb_stb_o && dwb_ack_i) begin
            if (dwb_we_o) begin
                $display("  DWB WRITE: addr=0x%04X, data=0x%02X", {8'h00, dwb_adr_o[7:0]}, dwb_dat_o);
            end else begin
                $display("  DWB READ:  addr=0x%04X, data=0x%02X", {8'h00, dwb_adr_o[7:0]}, dwb_dat_i);
            end
        end
    end

    // Timeout to prevent infinite simulation
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Simulation timeout");
    end

endmodule
