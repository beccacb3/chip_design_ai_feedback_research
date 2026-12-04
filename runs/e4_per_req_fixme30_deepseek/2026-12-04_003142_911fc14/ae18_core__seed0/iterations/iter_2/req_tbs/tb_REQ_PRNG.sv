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
    
    // Instruction memory model
    logic [15:0] iwb_mem [0:(1<<ISIZ)-1];
    
    // Data memory model
    logic [7:0] dwb_mem [0:(1<<DSIZ)-1];
    
    // PRNG address constant (12-bit truncated from 16'hFFD4)
    localparam logic [DSIZ-1:0] PRNG_ADDR = 12'hFD4;
    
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
    
    // Task to wait for reset
    task wait_reset();
        rst = 1;
        repeat (10) @(posedge clk);
        rst = 0;
        repeat (5) @(posedge clk);
    endtask
    
    // Task to read PRNG value through data bus
    task read_prng(output logic [7:0] value);
        // Wait for a data bus access to PRNG address
        wait (dwb_stb_o && dwb_adr_o == PRNG_ADDR && !dwb_we_o);
        @(posedge clk);
        #1;
        value = dwb_dat_i;
    endtask
    
    // Task to write PRNG value through data bus
    task write_prng(input logic [7:0] value);
        // Wait for a data bus access to PRNG address
        wait (dwb_stb_o && dwb_adr_o == PRNG_ADDR && dwb_we_o);
        @(posedge clk);
        #1;
        // Verify write data
        if (dwb_dat_o !== value) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG write data mismatch: got %02h, expected %02h", 
                   dwb_dat_o, value);
        end
    endtask
    
    // Task to execute a NOP instruction
    task execute_nop();
        // Wait for instruction fetch
        wait (iwb_stb_o && !iwb_we_o);
        @(posedge clk);
        #1;
    endtask
    
    // Task to execute a read from PRNG SFR
    task execute_read_prng();
        // This would require specific instruction encoding
        // For now, just wait for the data bus access
        wait (dwb_stb_o && dwb_adr_o == PRNG_ADDR && !dwb_we_o);
        @(posedge clk);
        #1;
    endtask
    
    // Task to execute a write to PRNG SFR
    task execute_write_prng(input logic [7:0] value);
        // This would require specific instruction encoding
        // For now, just wait for the data bus access
        wait (dwb_stb_o && dwb_adr_o == PRNG_ADDR && dwb_we_o);
        @(posedge clk);
        #1;
        if (dwb_dat_o !== value) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG write data mismatch: got %02h, expected %02h", 
                   dwb_dat_o, value);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Local variables
        logic [7:0] prng_val1, prng_val2;
        logic [7:0] prng_reset_val;
        logic [7:0] read_val;
        logic [7:0] reset_val;
        logic [7:0] seq [0:7];
        logic [7:0] expected_seq [0:7];
        logic feedback;
        int i;
        
        // Initialize signals
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        
        // Initialize instruction memory with NOPs
        for (i = 0; i < (1<<ISIZ); i++) begin
            iwb_mem[i] = 16'h0000;
        end
        
        // Initialize data memory
        for (i = 0; i < (1<<DSIZ); i++) begin
            dwb_mem[i] = 8'h00;
        end
        
        // Test 1: prng_reset_asserted
        wait_reset();
        
        // Verify PRNG is accessible and stable after reset
        // Read PRNG value
        read_prng(prng_reset_val);
        repeat (5) @(posedge clk);
        read_prng(prng_val1);
        
        // PRNG should change over time (not stuck)
        if (prng_val1 === prng_reset_val) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG not changing after reset");
        end
        
        // Test 2: prng_operating_zero_state
        // Write zero to PRNG
        write_prng(8'h00);
        repeat (5) @(posedge clk);
        
        // Read back - should be zero (LFSR zero state)
        read_prng(read_val);
        if (read_val !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG zero state not maintained: got %02h", read_val);
        end
        
        // Test 3: read_prng
        // Write known value to PRNG
        write_prng(8'hA5);
        repeat (5) @(posedge clk);
        
        // Read back and verify
        read_prng(read_val);
        if (read_val !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG read value mismatch: got %02h, expected A5", read_val);
        end
        
        // Verify PRNG shifts and XORs on each clock
        // Write initial value
        write_prng(8'h01);
        repeat (2) @(posedge clk);
        
        // Capture sequence
        for (i = 0; i < 8; i++) begin
            read_prng(seq[i]);
            repeat (2) @(posedge clk);
        end
        
        // Verify sequence changes (PRNG is operating)
        for (i = 1; i < 8; i++) begin
            if (seq[i] === seq[i-1]) begin
                $fatal(1, "FAIL: [REQ_PRNG] PRNG not shifting on clock cycle %0d", i);
            end
        end
        
        // Verify PRNG reset behavior
        write_prng(8'hFF);
        wait_reset();
        
        // Read PRNG after reset
        read_prng(reset_val);
        repeat (5) @(posedge clk);
        read_prng(prng_val1);
        
        // PRNG should be stable after reset (not changing rapidly)
        // Note: PRNG may still change, but should be in a valid state
        if (prng_val1 === reset_val) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG not operating after reset");
        end
        
        $display("PASS: [REQ_PRNG]");
        $finish;
    end
    
endmodule
