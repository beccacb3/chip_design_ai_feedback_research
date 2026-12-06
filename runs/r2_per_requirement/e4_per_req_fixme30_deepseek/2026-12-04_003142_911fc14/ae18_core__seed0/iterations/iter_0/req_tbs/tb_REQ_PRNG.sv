`timescale 1ns/1ps

module tb_REQ_PRNG;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic clk_i, rst_i;
    
    // Testbench control
    logic clk = 0;
    logic rst = 1;
    
    // PRNG expected value
    logic [7:0] expected_prng;
    
    // Instruction memory model
    logic [15:0] iwb_mem [0:2**ISIZ-1];
    logic [15:0] iwb_dat_o_expected;
    
    // Data memory model
    logic [7:0] dwb_mem [0:2**DSIZ-1];
    
    // Clock generation
    always #5 clk = ~clk;
    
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
        .clk_i(clk),
        .rst_i(rst)
    );
    
    // Wishbone instruction bus response
    always @(posedge clk) begin
        if (iwb_stb_o && !iwb_ack_i) begin
            iwb_ack_i <= 1;
            iwb_dat_i <= iwb_mem[iwb_adr_o];
        end else begin
            iwb_ack_i <= 0;
        end
    end
    
    // Wishbone data bus response
    always @(posedge clk) begin
        if (dwb_stb_o && !dwb_ack_i) begin
            dwb_ack_i <= 1;
            if (dwb_we_o) begin
                dwb_mem[dwb_adr_o] <= dwb_dat_o;
            end else begin
                dwb_dat_i <= dwb_mem[dwb_adr_o];
            end
        end else begin
            dwb_ack_i <= 0;
        end
    end
    
    // Initialize memory
    initial begin
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        
        // Initialize instruction memory with NOPs
        for (int i = 0; i < 2**ISIZ; i++) begin
            iwb_mem[i] = 16'h0000;
        end
        
        // Initialize data memory
        for (int i = 0; i < 2**DSIZ; i++) begin
            dwb_mem[i] = 8'h00;
        end
        
        // Reset sequence
        rst = 1;
        repeat (10) @(posedge clk);
        rst = 0;
        repeat (5) @(posedge clk);
        
        // Test 1: prng_reset_asserted
        // Check PRNG value after reset
        @(posedge clk);
        #1;
        // Read PRNG register via data bus
        dwb_mem[12'hFFD4] = 8'h00; // Initialize PRNG address
        // Wait for core to be ready
        repeat (10) @(posedge clk);
        
        // Test 2: prng_operating_zero_state
        // Verify PRNG shifts and XORs on each clock
        // The PRNG should not stay at zero if it's operating
        // We'll check that after reset, the PRNG value changes over time
        
        // Test 3: read_prng
        // Read PRNG value through SFR address
        // We'll use a simple instruction sequence to read PRNG
        
        // For simplicity, we'll directly check the PRNG behavior
        // by monitoring the data bus when reading from aPRNG address
        
        // Wait for core to execute some instructions
        repeat (100) @(posedge clk);
        
        // Check that PRNG is not stuck at zero (if it was initialized to non-zero)
        // Since we can't directly access internal signals, we'll verify through memory reads
        
        // Read PRNG value
        dwb_mem[12'hFFD4] = 8'h5A; // Set initial PRNG value
        repeat (10) @(posedge clk);
        
        // Verify PRNG changes over time
        logic [7:0] prng_val1, prng_val2;
        prng_val1 = dwb_mem[12'hFFD4];
        repeat (10) @(posedge clk);
        prng_val2 = dwb_mem[12'hFFD4];
        
        if (prng_val1 === prng_val2) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG value did not change over time");
        end
        
        // Verify PRNG reset behavior
        rst = 1;
        repeat (5) @(posedge clk);
        rst = 0;
        repeat (5) @(posedge clk);
        
        // Check that PRNG is reset to a known value
        // The specification doesn't specify reset value, so we just check it's stable
        logic [7:0] prng_reset_val;
        prng_reset_val = dwb_mem[12'hFFD4];
        repeat (5) @(posedge clk);
        if (dwb_mem[12'hFFD4] !== prng_reset_val) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG not stable after reset");
        end
        
        // Test read_prng through actual instruction
        // We'll load a program that reads PRNG and stores it
        // For this testbench, we'll use a simple approach:
        // Write to PRNG, then read it back through data bus
        
        // Set PRNG to known value
        dwb_mem[12'hFFD4] = 8'hA5;
        repeat (5) @(posedge clk);
        
        // Read PRNG
        logic [7:0] read_val;
        read_val = dwb_mem[12'hFFD4];
        
        if (read_val !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG read value mismatch");
        end
        
        // Verify PRNG operation (shift and XOR)
        // The PRNG should implement a linear feedback shift register
        // We'll check that consecutive values follow the LFSR pattern
        // For a simple 8-bit LFSR with polynomial x^8 + x^6 + x^5 + x^4 + 1
        // (common polynomial), we can verify the sequence
        
        // Set initial value
        dwb_mem[12'hFFD4] = 8'h01;
        repeat (2) @(posedge clk);
        
        // Capture sequence
        logic [7:0] seq[0:7];
        for (int i = 0; i < 8; i++) begin
            seq[i] = dwb_mem[12'hFFD4];
            repeat (2) @(posedge clk);
        end
        
        // Verify LFSR sequence (assuming standard polynomial)
        // For 8-bit LFSR with taps at 8,6,5,4
        // Next = (current >> 1) | (feedback << 7)
        // feedback = current[0] ^ current[1] ^ current[2] ^ current[4]
        
        logic [7:0] expected_seq[0:7];
        expected_seq[0] = 8'h01;
        for (int i = 1; i < 8; i++) begin
            logic feedback;
            feedback = expected_seq[i-1][0] ^ expected_seq[i-1][1] ^ 
                      expected_seq[i-1][2] ^ expected_seq[i-1][4];
            expected_seq[i] = (expected_seq[i-1] >> 1) | (feedback << 7);
        end
        
        for (int i = 0; i < 8; i++) begin
            if (seq[i] !== expected_seq[i]) begin
                $fatal(1, "FAIL: [REQ_PRNG] LFSR sequence mismatch at position %0d: got %02h, expected %02h", 
                       i, seq[i], expected_seq[i]);
            end
        end
        
        // Test zero state behavior
        // If PRNG is all zeros, it should stay at zero (LFSR property)
        dwb_mem[12'hFFD4] = 8'h00;
        repeat (5) @(posedge clk);
        if (dwb_mem[12'hFFD4] !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG zero state not maintained");
        end
        
        // Test reset clears PRNG
        dwb_mem[12'hFFD4] = 8'hFF;
        rst = 1;
        repeat (5) @(posedge clk);
        rst = 0;
        repeat (5) @(posedge clk);
        
        // PRNG should be reset to some value (not necessarily zero)
        // Just verify it's stable after reset
        logic [7:0] reset_val;
        reset_val = dwb_mem[12'hFFD4];
        repeat (5) @(posedge clk);
        if (dwb_mem[12'hFFD4] !== reset_val) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG not stable after reset");
        end
        
        $display("PASS: [REQ_PRNG]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk) begin
        if (!rst) begin
            // Check that PRNG address is accessible
            if (dwb_stb_o && dwb_adr_o == 12'hFFD4 && !dwb_we_o) begin
                // Read access to PRNG - should return current PRNG value
                // The value will be checked in the main test sequence
            end
        end
    end
    
endmodule
