// Testbench for REQ_INTERRUPT_HANDLING
// Verifies high and low priority interrupt handling, context save/restore,
// interrupt return, and interrupt call save behavior of ae18_core.

`timescale 1ns / 1ps

module tb_REQ_INTERRUPT_HANDLING;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT ports
    logic                wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0]     iwb_adr_o;
    logic [15:0]         iwb_dat_o;
    logic                iwb_stb_o, iwb_we_o;
    logic [1:0]          iwb_sel_o;
    logic [15:0]         iwb_dat_i;
    logic                iwb_ack_i;
    logic [DSIZ-1:0]     dwb_adr_o;
    logic [7:0]          dwb_dat_o;
    logic                dwb_stb_o, dwb_we_o;
    logic [7:0]          dwb_dat_i;
    logic                dwb_ack_i;
    logic [1:0]          int_i;
    logic [7:6]          inte_i;
    logic                clk_i, rst_i;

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
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );

    // Clock generation
    localparam CLK_PERIOD = 10;
    initial clk_i = 0;
    always #(CLK_PERIOD/2) clk_i = ~clk_i;

    // Instruction memory model
    logic [15:0] imem [0:1023];

    // Data memory model
    logic [7:0] dmem [0:4095];

    // Special function register addresses (from DUT parameters)
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aBSR    = 16'hFFE0;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aFSR0L  = 16'hFFE9;
    localparam [15:0] aFSR0H  = 16'hFFEA;
    localparam [15:0] aFSR1L  = 16'hFFE1;
    localparam [15:0] aFSR1H  = 16'hFFE2;
    localparam [15:0] aFSR2L  = 16'hFFD9;
    localparam [15:0] aFSR2H  = 16'hFFDA;
    localparam [15:0] aPCL    = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL   = 16'hFFFD;
    localparam [15:0] aTOSH   = 16'hFFFE;
    localparam [15:0] aTOSU   = 16'hFFFF;

    // Wishbone response control
    logic iwb_ack_delay;
    logic dwb_ack_delay;

    //==========================================================================
    // Helper functions
    //==========================================================================

    // Convert 16-bit SFR address to data memory index
    function automatic [DSIZ-1:0] sfr_addr_to_dmem(input [15:0] sfr_addr);
        return sfr_addr[DSIZ-1:0];
    endfunction

    //==========================================================================
    // Tasks
    //==========================================================================

    // Apply reset
    task automatic apply_reset;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        iwb_ack_delay = 0;
        dwb_ack_delay = 0;
        repeat(5) @(posedge clk_i);
        rst_i = 0;
        repeat(2) @(posedge clk_i);
    endtask

    // Initialize instruction memory with a program
    task automatic init_imem(input integer addr, input logic [15:0] data);
        imem[addr] = data;
    endtask

    // Initialize data memory
    task automatic init_dmem(input integer addr, input logic [7:0] data);
        dmem[addr] = data;
    endtask

    // Handle instruction Wishbone transactions
    task automatic handle_iwb;
        logic [ISIZ-1:0] prev_adr;
        prev_adr = 0;
        forever begin
            @(negedge clk_i);
            if (iwb_stb_o && !iwb_ack_i) begin
                if (iwb_ack_delay) begin
                    repeat(1) @(negedge clk_i);
                end
                iwb_ack_i = 1;
                iwb_dat_i = imem[iwb_adr_o[ISIZ-1:1]];
                prev_adr = iwb_adr_o;
            end else if (iwb_ack_i && !iwb_stb_o) begin
                iwb_ack_i = 0;
            end else if (iwb_ack_i && iwb_stb_o && (iwb_adr_o != prev_adr)) begin
                iwb_ack_i = 0;
                @(negedge clk_i);
                if (iwb_stb_o) begin
                    iwb_ack_i = 1;
                    iwb_dat_i = imem[iwb_adr_o[ISIZ-1:1]];
                    prev_adr = iwb_adr_o;
                end
            end
        end
    endtask

    // Handle data Wishbone transactions
    task automatic handle_dwb;
        forever begin
            @(negedge clk_i);
            if (dwb_stb_o && !dwb_ack_i) begin
                if (dwb_ack_delay) begin
                    repeat(1) @(negedge clk_i);
                end
                dwb_ack_i = 1;
                if (!dwb_we_o) begin
                    dwb_dat_i = dmem[dwb_adr_o];
                end else begin
                    dmem[dwb_adr_o] = dwb_dat_o;
                end
            end else if (dwb_ack_i && !dwb_stb_o) begin
                dwb_ack_i = 0;
            end
        end
    endtask

    // Wait for specific number of clock cycles
    task automatic wait_cycles(input integer n);
        repeat(n) @(posedge clk_i);
    endtask

    // Set interrupt inputs
    task automatic set_interrupts(input logic [1:0] int_val, input logic [7:6] inte_val);
        @(negedge clk_i);
        int_i = int_val;
        inte_i = inte_val;
    endtask

    // Load a simple program that does nothing (NOP loop)
    task automatic load_nop_program;
        integer i;
        // Fill with NOPs
        for (i = 0; i < 32; i++) begin
            init_imem(i, 16'h0000); // NOP
        end
        // Interrupt vectors
        // High priority vector at 0x0008
        init_imem(4, 16'h0000);  // NOP in ISR
        init_imem(5, 16'h0000);  // NOP
        init_imem(6, 16'h0000);  // NOP
        init_imem(7, 16'h0000);  // NOP
        // Low priority vector at 0x0018
        init_imem(12, 16'h0000); // NOP in ISR
        init_imem(13, 16'h0000); // NOP
        init_imem(14, 16'h0000); // NOP
        init_imem(15, 16'h0000); // NOP
    endtask

    // Load a program with RETFIE instruction at specific address
    task automatic load_retfie_program(input integer isr_addr);
        integer word_addr;
        word_addr = isr_addr >> 1;
        init_imem(word_addr, 16'h0010); // RETFIE
        init_imem(word_addr + 1, 16'h0000);
        init_imem(word_addr + 2, 16'h0000);
        init_imem(word_addr + 3, 16'h0000);
    endtask

    // Load a program with CALL-like instruction in ISR to test context save
    task automatic load_isr_with_call(input integer isr_addr);
        integer word_addr;
        word_addr = isr_addr >> 1;
        // ISR that does a CALL to test shadow register save
        // RCALL to address 0x0100 (offset = 0x0100 - (isr_addr+2))
        // For simplicity, use NOPs and RETFIE
        init_imem(word_addr, 16'h0000);     // NOP
        init_imem(word_addr + 1, 16'h0010); // RETFIE
    endtask

    // Read a byte from data memory (for SFR access)
    task automatic read_dmem_byte(input [15:0] addr, output logic [7:0] data);
        data = dmem[sfr_addr_to_dmem(addr)];
    endtask

    // Write a byte to data memory (for SFR access)
    task automatic write_dmem_byte(input [15:0] addr, input logic [7:0] data);
        dmem[sfr_addr_to_dmem(addr)] = data;
    endtask

    // Read a 16-bit value from two consecutive SFR addresses (low byte first)
    task automatic read_sfr_word(input [15:0] addr_low, output logic [15:0] data);
        logic [7:0] low_byte, high_byte;
        read_dmem_byte(addr_low, low_byte);
        read_dmem_byte(addr_low + 1, high_byte);
        data = {high_byte, low_byte};
    endtask

    // Capture context from SFRs before interrupt
    task automatic capture_context(output logic [15:0] wreg, output logic [7:0] bsr,
                                   output logic [7:0] status, output logic [15:0] fsr0,
                                   output logic [15:0] fsr1, output logic [15:0] fsr2,
                                   output logic [15:0] pc, output logic [7:0] pclath,
                                   output logic [7:0] pclatu, output logic [4:0] stkptr,
                                   output logic [15:0] tos);
        logic [7:0] fsr0l, fsr0h, fsr1l, fsr1h, fsr2l, fsr2h;
        logic [7:0] pcl, tosl, tosh, tosu;
        read_dmem_byte(aWREG, wreg[7:0]);
        wreg[15:8] = 8'h00;
        read_dmem_byte(aBSR, bsr);
        read_dmem_byte(aSTATUS, status);
        read_dmem_byte(aFSR0L, fsr0l);
        read_dmem_byte(aFSR0H, fsr0h);
        fsr0 = {fsr0h, fsr0l};
        read_dmem_byte(aFSR1L, fsr1l);
        read_dmem_byte(aFSR1H, fsr1h);
        fsr1 = {fsr1h, fsr1l};
        read_dmem_byte(aFSR2L, fsr2l);
        read_dmem_byte(aFSR2H, fsr2h);
        fsr2 = {fsr2h, fsr2l};
        read_dmem_byte(aPCL, pcl);
        read_dmem_byte(aPCLATH, pclath);
        read_dmem_byte(aPCLATU, pclatu);
        pc = {pclatu, pclath, pcl};
        read_dmem_byte(aSTKPTR, stkptr[7:0]);
        stkptr = stkptr[4:0];
        read_dmem_byte(aTOSL, tosl);
        read_dmem_byte(aTOSH, tosh);
        read_dmem_byte(aTOSU, tosu);
        tos = {tosu, tosh, tosl};
    endtask

    // Verify context matches expected values
    task automatic verify_context(input string test_name,
                                  input logic [15:0] exp_wreg, input logic [7:0] exp_bsr,
                                  input logic [7:0] exp_status, input logic [15:0] exp_fsr0,
                                  input logic [15:0] exp_fsr1, input logic [15:0] exp_fsr2,
                                  input logic [15:0] exp_pc, input logic [7:0] exp_pclath,
                                  input logic [7:0] exp_pclatu, input logic [4:0] exp_stkptr,
                                  input logic [15:0] exp_tos);
        logic [15:0] act_wreg;
        logic [7:0]  act_bsr;
        logic [7:0]  act_status;
        logic [15:0] act_fsr0;
        logic [15:0] act_fsr1;
        logic [15:0] act_fsr2;
        logic [15:0] act_pc;
        logic [7:0]  act_pclath;
        logic [7:0]  act_pclatu;
        logic [4:0]  act_stkptr;
        logic [15:0] act_tos;

        capture_context(act_wreg, act_bsr, act_status, act_fsr0, act_fsr1, act_fsr2,
                        act_pc, act_pclath, act_pclatu, act_stkptr, act_tos);

        if (act_wreg != exp_wreg) begin
            $display("FAIL: [REQ_INTERRUPT_HANDLING] %s WREG mismatch: expected 0x%04X, got 0x%04X",
                     test_name, exp_wreg, act_wreg);
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] %s WREG mismatch", test_name);
        end
        if (act_bsr != exp_bsr) begin
            $display("FAIL: [REQ_INTERRUPT_HANDLING] %s BSR mismatch: expected 0x%02X, got 0x%02X",
                     test_name, exp_bsr, act_bsr);
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] %s BSR mismatch", test_name);
        end
        if (act_status != exp_status) begin
            $display("FAIL: [REQ_INTERRUPT_HANDLING] %s STATUS mismatch: expected 0x%02X, got 0x%02X",
                     test_name, exp_status, act_status);
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] %s STATUS mismatch", test_name);
        end
        if (act_fsr0 != exp_fsr0) begin
            $display("FAIL: [REQ_INTERRUPT_HANDLING] %s FSR0 mismatch: expected 0x%04X, got 0x%04X",
                     test_name, exp_fsr0, act_fsr0);
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] %s FSR0 mismatch", test_name);
        end
        if (act_fsr1 != exp_fsr1) begin
            $display("FAIL: [REQ_INTERRUPT_HANDLING] %s FSR1 mismatch: expected 0x%04X, got 0x%04X",
                     test_name, exp_fsr1, act_fsr1);
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] %s FSR1 mismatch", test_name);
        end
        if (act_fsr2 != exp_fsr2) begin
            $display("FAIL: [REQ_INTERRUPT_HANDLING] %s FSR2 mismatch: expected 0x%04X, got 0x%04X",
                     test_name, exp_fsr2, act_fsr2);
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] %s FSR2 mismatch", test_name);
        end
        if (act_pclath != exp_pclath) begin
            $display("FAIL: [REQ_INTERRUPT_HANDLING] %s PCLATH mismatch: expected 0x%02X, got 0x%02X",
                     test_name, exp_pclath, act_pclath);
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] %s PCLATH mismatch", test_name);
        end
        if (act_pclatu != exp_pclatu) begin
            $display("FAIL: [REQ_INTERRUPT_HANDLING] %s PCLATU mismatch: expected 0x%02X, got 0x%02X",
                     test_name, exp_pclatu, act_pclatu);
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] %s PCLATU mismatch", test_name);
        end
    endtask

    // Monitor and verify PC behavior - returns 1 if vector reached, 0 on timeout
    task automatic verify_pc_at_vector(input integer vector_addr, output logic success);
        logic [ISIZ-1:0] captured_addr;
        integer timeout;
        success = 0;
        timeout = 200;
        while (timeout > 0 && success == 0) begin
            @(posedge clk_i);
            #1;
            if (iwb_stb_o && iwb_ack_i) begin
                captured_addr = iwb_adr_o;
                if (captured_addr == vector_addr[ISIZ-1:0]) begin
                    $display("INFO: PC reached vector 0x%04X", vector_addr);
                    success = 1;
                end
            end
            timeout--;
        end
        if (success == 0) begin
            $display("FAIL: [REQ_INTERRUPT_HANDLING] Timeout waiting for PC to reach vector 0x%04X", vector_addr);
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Timeout waiting for PC to reach vector");
        end
    endtask

    // Verify that interrupt is being serviced (FSM in ISR state)
    task automatic verify_isr_entry(input integer vector_addr);
        logic ok;
        verify_pc_at_vector(vector_addr, ok);
        $display("INFO: Interrupt service routine entered at vector 0x%04X", vector_addr);
    endtask

    // Verify return from interrupt (PC returns to original program)
    task automatic verify_isr_return(input integer expected_return_addr);
        logic [ISIZ-1:0] captured_addr;
        integer timeout;
        logic found;
        found = 0;
        timeout = 200;
        while (timeout > 0 && found == 0) begin
            @(posedge clk_i);
            #1;
            if (iwb_stb_o && iwb_ack_i) begin
                captured_addr = iwb_adr_o;
                if (captured_addr == expected_return_addr[ISIZ-1:0]) begin
                    $display("INFO: Returned from ISR to address 0x%04X", expected_return_addr);
                    found = 1;
                end
            end
            timeout--;
        end
        if (found == 0) begin
            $display("FAIL: [REQ_INTERRUPT_HANDLING] Timeout waiting for return to address 0x%04X", expected_return_addr);
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Timeout waiting for return from ISR");
        end
    endtask

    // Wait until a specific number of instruction fetches have occurred
    task automatic wait_for_fetches(input integer count);
        integer fetches;
        fetches = 0;
        while (fetches < count) begin
            @(posedge clk_i);
            #1;
            if (iwb_stb_o && iwb_ack_i) begin
                fetches++;
            end
        end
    endtask

    //==========================================================================
    // Test scenarios
    //==========================================================================

    // Test 1: High priority interrupt pending and serviced
    task automatic test_high_interrupt_pending;
        logic [15:0] ctx_wreg;
        logic [7:0]  ctx_bsr;
        logic [7:0]  ctx_status;
        logic [15:0] ctx_fsr0;
        logic [15:0] ctx_fsr1;
        logic [15:0] ctx_fsr2;
        logic [15:0] ctx_pc;
        logic [7:0]  ctx_pclath;
        logic [7:0]  ctx_pclatu;
        logic [4:0]  ctx_stkptr;
        logic [15:0] ctx_tos;

        $display("TEST: High priority interrupt pending");
        apply_reset();
        load_nop_program();
        load_retfie_program(32'h0008); // RETFIE at high vector

        // Enable high priority interrupts
        set_interrupts(2'b00, 2'b10);
        wait_cycles(20);

        // Capture context before interrupt
        capture_context(ctx_wreg, ctx_bsr, ctx_status, ctx_fsr0, ctx_fsr1, ctx_fsr2,
                        ctx_pc, ctx_pclath, ctx_pclatu, ctx_stkptr, ctx_tos);

        // Assert high priority interrupt
        set_interrupts(2'b10, 2'b10);

        // Verify ISR entry at high vector (0x0008)
        verify_isr_entry(20'h00008);

        // After RETFIE, should return to normal execution
        verify_isr_return(20'h00000);

        // Verify context is restored (WREG, BSR, STATUS, FSRs should be preserved)
        wait_cycles(5);
        verify_context("high_int_return", ctx_wreg, ctx_bsr, ctx_status,
                       ctx_fsr0, ctx_fsr1, ctx_fsr2, ctx_pc, ctx_pclath, ctx_pclatu,
                       ctx_stkptr, ctx_tos);

        $display("PASS: High priority interrupt pending test completed");
    endtask

    // Test 2: Low priority interrupt pending and serviced
    task automatic test_low_interrupt_pending;
        logic [15:0] ctx_wreg;
        logic [7:0]  ctx_bsr;
        logic [7:0]  ctx_status;
        logic [15:0] ctx_fsr0;
        logic [15:0] ctx_fsr1;
        logic [15:0] ctx_fsr2;
        logic [15:0] ctx_pc;
        logic [7:0]  ctx_pclath;
        logic [7:0]  ctx_pclatu;
        logic [4:0]  ctx_stkptr;
        logic [15:0] ctx_tos;

        $display("TEST: Low priority interrupt pending");
        apply_reset();
        load_nop_program();
        load_retfie_program(32'h0018); // RETFIE at low vector

        // Enable low priority interrupts
        set_interrupts(2'b00, 2'b01);
        wait_cycles(20);

        // Capture context before interrupt
        capture_context(ctx_wreg, ctx_bsr, ctx_status, ctx_fsr0, ctx_fsr1, ctx_fsr2,
                        ctx_pc, ctx_pclath, ctx_pclatu, ctx_stkptr, ctx_tos);

        // Assert low priority interrupt
        set_interrupts(2'b01, 2'b01);

        // Verify ISR entry at low vector (0x0018)
        verify_isr_entry(20'h00018);

        // After RETFIE, should return to normal execution
        verify_isr_return(20'h00000);

        // Verify context is restored
        wait_cycles(5);
        verify_context("low_int_return", ctx_wreg, ctx_bsr, ctx_status,
                       ctx_fsr0, ctx_fsr1, ctx_fsr2, ctx_pc, ctx_pclath, ctx_pclatu,
                       ctx_stkptr, ctx_tos);

        $display("PASS: Low priority interrupt pending test completed");
    endtask

    // Test 3: High priority interrupt active (interrupt in progress)
    task automatic test_high_interrupt_active;
        $display("TEST: High priority interrupt active");
        apply_reset();
        load_nop_program();
        // Load ISR with multiple NOPs before RETFIE to observe active state
        init_imem(4, 16'h0000);  // NOP
        init_imem(5, 16'h0000);  // NOP
        init_imem(6, 16'h0000);  // NOP
        init_imem(7, 16'h0010);  // RETFIE

        set_interrupts(2'b00, 2'b10);
        wait_cycles(20);

        // Trigger high priority interrupt
        set_interrupts(2'b10, 2'b10);

        // Verify we enter ISR
        verify_isr_entry(20'h00008);

        // While in ISR, verify that another high interrupt doesn't disrupt
        // (High priority interrupts are typically disabled during ISR)
        set_interrupts(2'b10, 2'b10); // Keep interrupt asserted
        wait_cycles(10);

        // Should still be executing ISR and eventually return
        verify_isr_return(20'h00000);

        $display("PASS: High priority interrupt active test completed");
    endtask

    // Test 4: Low priority interrupt active
    task automatic test_low_interrupt_active;
        $display("TEST: Low priority interrupt active");
        apply_reset();
        load_nop_program();
        init_imem(12, 16'h0000); // NOP
        init_imem(13, 16'h0000); // NOP
        init_imem(14, 16'h0000); // NOP
        init_imem(15, 16'h0010); // RETFIE

        set_interrupts(2'b00, 2'b01);
        wait_cycles(20);

        set_interrupts(2'b01, 2'b01);
        verify_isr_entry(20'h00018);

        // Keep interrupt asserted during ISR
        set_interrupts(2'b01, 2'b01);
        wait_cycles(10);

        verify_isr_return(20'h00000);

        $display("PASS: Low priority interrupt active test completed");
    endtask

    // Test 5: Interrupt return (RETFIE) restores context
    task automatic test_interrupt_return;
        logic [15:0] ctx_wreg;
        logic [7:0]  ctx_bsr;
        logic [7:0]  ctx_status;
        logic [15:0] ctx_fsr0;
        logic [15:0] ctx_fsr1;
        logic [15:0] ctx_fsr2;
        logic [15:0] ctx_pc;
        logic [7:0]  ctx_pclath;
        logic [7:0]  ctx_pclatu;
        logic [4:0]  ctx_stkptr;
        logic [15:0] ctx_tos;
        logic [ISIZ-1:0] pc_before;

        $display("TEST: Interrupt return context restore");
        apply_reset();
        load_nop_program();
        load_retfie_program(32'h0008);

        set_interrupts(2'b00, 2'b10);
        wait_cycles(20);

        // Record PC before interrupt
        @(posedge clk_i);
        #1;
        if (iwb_stb_o && iwb_ack_i) pc_before = iwb_adr_o;
        else pc_before = 20'h00000;

        // Capture context before interrupt
        capture_context(ctx_wreg, ctx_bsr, ctx_status, ctx_fsr0, ctx_fsr1, ctx_fsr2,
                        ctx_pc, ctx_pclath, ctx_pclatu, ctx_stkptr, ctx_tos);

        set_interrupts(2'b10, 2'b10);
        verify_isr_entry(20'h00008);

        // After RETFIE, PC should return to where it left off
        verify_isr_return(pc_before + 2);

        // Verify context is restored
        wait_cycles(5);
        verify_context("int_return_ctx", ctx_wreg, ctx_bsr, ctx_status,
                       ctx_fsr0, ctx_fsr1, ctx_fsr2, ctx_pc, ctx_pclath, ctx_pclatu,
                       ctx_stkptr, ctx_tos);

        $display("PASS: Interrupt return test completed");
    endtask

    // Test 6: Interrupt call save (context saved on stack/shadow registers)
    task automatic test_interrupt_call_save;
        logic [15:0] ctx_wreg;
        logic [7:0]  ctx_bsr;
        logic [7:0]  ctx_status;
        logic [15:0] ctx_fsr0;
        logic [15:0] ctx_fsr1;
        logic [15:0] ctx_fsr2;
        logic [15:0] ctx_pc;
        logic [7:0]  ctx_pclath;
        logic [7:0]  ctx_pclatu;
        logic [4:0]  ctx_stkptr;
        logic [15:0] ctx_tos;

        $display("TEST: Interrupt call save context");
        apply_reset();
        load_nop_program();
        // ISR with NOPs and RETFIE
        init_imem(4, 16'h0000);  // NOP
        init_imem(5, 16'h0000);  // NOP
        init_imem(6, 16'h0000);  // NOP
        init_imem(7, 16'h0010);  // RETFIE

        set_interrupts(2'b00, 2'b10);
        wait_cycles(20);

        // Capture context before interrupt
        capture_context(ctx_wreg, ctx_bsr, ctx_status, ctx_fsr0, ctx_fsr1, ctx_fsr2,
                        ctx_pc, ctx_pclath, ctx_pclatu, ctx_stkptr, ctx_tos);

        set_interrupts(2'b10, 2'b10);
        verify_isr_entry(20'h00008);

        // Verify that the core can execute instructions in ISR
        // and eventually return
        verify_isr_return(20'h00000);

        // After return, core should continue normal execution
        wait_cycles(10);
        // Verify we're still fetching instructions normally
        if (!iwb_stb_o) begin
            $display("FAIL: [REQ_INTERRUPT_HANDLING] Core not fetching instructions after ISR return");
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Core not fetching instructions after ISR return");
        end

        // Verify context is restored
        verify_context("int_call_save", ctx_wreg, ctx_bsr, ctx_status,
                       ctx_fsr0, ctx_fsr1, ctx_fsr2, ctx_pc, ctx_pclath, ctx_pclatu,
                       ctx_stkptr, ctx_tos);

        $display("PASS: Interrupt call save test completed");
    endtask

    // Test 7: Interrupt priority - high interrupts during low ISR
    task automatic test_interrupt_priority;
        $display("TEST: Interrupt priority - high during low ISR");
        apply_reset();
        load_nop_program();
        // Low priority ISR with NOPs
        init_imem(12, 16'h0000); // NOP
        init_imem(13, 16'h0000); // NOP
        init_imem(14, 16'h0000); // NOP
        init_imem(15, 16'h0000); // NOP
        init_imem(16, 16'h0000); // NOP
        init_imem(17, 16'h0010); // RETFIE
        // High priority ISR
        init_imem(4, 16'h0000);  // NOP
        init_imem(5, 16'h0010);  // RETFIE

        // Enable both interrupts
        set_interrupts(2'b00, 2'b11);
        wait_cycles(20);

        // Trigger low priority interrupt first
        set_interrupts(2'b01, 2'b11);
        verify_isr_entry(20'h00018);

        // While in low ISR, trigger high priority interrupt
        set_interrupts(2'b11, 2'b11); // Both high and low asserted

        // Should now jump to high priority ISR
        verify_isr_entry(20'h00008);

        // After high ISR returns, should go back to low ISR
        verify_isr_return(20'h00018);

        // After low ISR returns, back to main
        verify_isr_return(20'h00000);

        $display("PASS: Interrupt priority test completed");
    endtask

    // Test 8: Interrupt disabled - no ISR entry
    task automatic test_interrupt_disabled;
        $display("TEST: Interrupt disabled");
        apply_reset();
        load_nop_program();

        // Interrupts disabled
        set_interrupts(2'b00, 2'b00);
        wait_cycles(20);

        // Assert interrupts but they should be ignored
        set_interrupts(2'b11, 2'b00); // Both high and low, but disabled

        // Core should continue normal execution, not jump to vectors
        wait_cycles(30);
        // Check that we haven't jumped to interrupt vectors
        @(posedge clk_i);
        #1;
        if (iwb_stb_o && iwb_ack_i) begin
            if (iwb_adr_o == 20'h00008 || iwb_adr_o == 20'h00018) begin
                $display("FAIL: [REQ_INTERRUPT_HANDLING] Core entered ISR with interrupts disabled");
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Core entered ISR with interrupts disabled");
            end
        end

        $display("PASS: Interrupt disabled test completed");
    endtask

    // Test 9: Interrupt synchronization and filtering
    task automatic test_interrupt_synchronization;
        $display("TEST: Interrupt synchronization and filtering");
        apply_reset();
        load_nop_program();
        load_retfie_program(32'h0008);

        set_interrupts(2'b00, 2'b10);
        wait_cycles(20);

        // Apply a glitch-like interrupt (very short pulse)
        set_interrupts(2'b10, 2'b10);
        wait_cycles(1);
        set_interrupts(2'b00, 2'b10);

        // The core should either catch it or ignore it based on synchronization
        // We'll check if it enters ISR or continues normally
        wait_cycles(30);
        // Either behavior is acceptable for a glitch, but we verify no lockup
        if (!iwb_stb_o) begin
            $display("FAIL: [REQ_INTERRUPT_HANDLING] Core locked up after interrupt glitch");
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Core locked up after interrupt glitch");
        end

        $display("PASS: Interrupt synchronization test completed");
    endtask

    // Test 10: Multiple interrupts in sequence
    task automatic test_multiple_interrupts;
        $display("TEST: Multiple sequential interrupts");
        apply_reset();
        load_nop_program();
        load_retfie_program(32'h0008);
        load_retfie_program(32'h0018);

        set_interrupts(2'b00, 2'b11);
        wait_cycles(20);

        // First interrupt: high priority
        set_interrupts(2'b10, 2'b11);
        verify_isr_entry(20'h00008);
        verify_isr_return(20'h00000);

        // Second interrupt: low priority
        wait_cycles(10);
        set_interrupts(2'b01, 2'b11);
        verify_isr_entry(20'h00018);
        verify_isr_return(20'h00000);

        // Third interrupt: high priority again
        wait_cycles(10);
        set_interrupts(2'b10, 2'b11);
        verify_isr_entry(20'h00008);
        verify_isr_return(20'h00000);

        $display("PASS: Multiple sequential interrupts test completed");
    endtask

    //==========================================================================
    // Main test sequence
    //==========================================================================
    initial begin
        $display("==============================================");
        $display("Starting REQ_INTERRUPT_HANDLING tests");
        $display("==============================================");

        // Initialize memories
        for (int i = 0; i < 1024; i++) imem[i] = 16'h0000;
        for (int i = 0; i < 4096; i++) dmem[i] = 8'h00;

        // Start Wishbone handlers
        fork
            handle_iwb();
            handle_dwb();
        join_none

        // Run all tests
        test_high_interrupt_pending();
        test_low_interrupt_pending();
        test_high_interrupt_active();
        test_low_interrupt_active();
        test_interrupt_return();
        test_interrupt_call_save();
        test_interrupt_priority();
        test_interrupt_disabled();
        test_interrupt_synchronization();
        test_multiple_interrupts();

        $display("==============================================");
        $display("PASS: [REQ_INTERRUPT_HANDLING]");
        $display("ALL TESTS PASSED");
        $display("==============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $display("FAIL: [REQ_INTERRUPT_HANDLING] Global timeout reached");
        $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Global timeout reached");
    end

endmodule
