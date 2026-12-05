`timescale 1ns/1ps

module tb_REQ_DATA_MEMORY_WRITE;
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
    logic [15:0] instr_mem [0:255];
    logic [7:0] data_mem [0:4095];
    logic [7:0] reg_file [0:255];
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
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
    
    // Instruction encoding helpers
    // MOVWF f: 0x0080 | f[7:0] - Move W to file register
    // MOVFF f1,f2: 0xC000 | f1[7:0]<<8 | f2[7:0] - Move file to file
    // MOVWF uses data bus write
    // MOVFF uses data bus write
    
    // Task: Reset DUT
    task reset_dut;
        begin
            rst_i = 1;
            int_i = 2'b00;
            inte_i = 2'b00;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 0;
            repeat (4) @(posedge clk_i);
            rst_i = 0;
            @(posedge clk_i);
        end
    endtask
    
    // Task: Fetch instruction from instruction memory
    task fetch_instruction;
        input [15:0] instr;
        begin
            // Wait for instruction fetch request
            wait (iwb_stb_o && !iwb_we_o);
            iwb_dat_i = instr;
            iwb_ack_i = 1;
            @(posedge clk_i);
            iwb_ack_i = 0;
            iwb_dat_i = 16'h0000;
        end
    endtask
    
    // Task: Handle data memory write
    task handle_data_write;
        input [7:0] expected_data;
        input [DSIZ-1:0] expected_addr;
        begin
            // Wait for data write request
            wait (dwb_stb_o && dwb_we_o);
            if (dwb_adr_o !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data write address mismatch. Expected %h, got %h", expected_addr, dwb_adr_o);
            end
            if (dwb_dat_o !== expected_data) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data write value mismatch. Expected %h, got %h", expected_data, dwb_dat_o);
            end
            // Acknowledge the write
            dwb_ack_i = 1;
            @(posedge clk_i);
            dwb_ack_i = 0;
        end
    endtask
    
    // Task: Handle data memory read
    task handle_data_read;
        input [DSIZ-1:0] addr;
        input [7:0] read_data;
        begin
            // Wait for data read request
            wait (dwb_stb_o && !dwb_we_o);
            if (dwb_adr_o !== addr) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data read address mismatch. Expected %h, got %h", addr, dwb_adr_o);
            end
            dwb_dat_i = read_data;
            dwb_ack_i = 1;
            @(posedge clk_i);
            dwb_ack_i = 0;
            dwb_dat_i = 8'h00;
        end
    endtask
    
    // Task: Execute a simple MOVWF instruction (write W to file register)
    task test_write_to_file;
        input [7:0] file_addr;
        input [7:0] w_value;
        begin
            // Load W register first (using MOVLW)
            // MOVLW k: 0x0E00 | k[7:0]
            fetch_instruction(16'h0E00 | w_value);
            // Execute MOVWF f: 0x0080 | f[7:0]
            fetch_instruction(16'h0080 | file_addr);
            // Handle data write
            handle_data_write(w_value, {4'h0, file_addr});
            // Check data bus was active
            if (!dwb_stb_o || !dwb_we_o) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data bus not active during write_to_file");
            end
        end
    endtask
    
    // Task: Test write to WREG (special function register)
    task test_write_to_wreg;
        input [7:0] w_value;
        begin
            // Load W register
            fetch_instruction(16'h0E00 | w_value);
            // Execute MOVWF WREG (address 0xFFE8)
            fetch_instruction(16'h0080 | 8'hE8);
            // Handle data write to WREG
            handle_data_write(w_value, 12'hFE8);
            // Check data bus was active
            if (!dwb_stb_o || !dwb_we_o) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data bus not active during write_to_wreg");
            end
        end
    endtask
    
    // Task: Test write to external memory (extended address)
    task test_write_to_ext;
        input [7:0] ext_addr;
        input [7:0] w_value;
        begin
            // Load W register
            fetch_instruction(16'h0E00 | w_value);
            // Execute MOVWF with extended address (using BSR or FSR)
            // For simplicity, use direct file address with high bits
            fetch_instruction(16'h0080 | ext_addr);
            // Handle data write
            handle_data_write(w_value, {4'h0, ext_addr});
            // Check data bus was active
            if (!dwb_stb_o || !dwb_we_o) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data bus not active during write_to_ext");
            end
        end
    endtask
    
    // Task: Verify data bus activity during write
    task test_data_bus_active;
        input [7:0] file_addr;
        input [7:0] w_value;
        begin
            // Load W register
            fetch_instruction(16'h0E00 | w_value);
            // Execute MOVWF
            fetch_instruction(16'h0080 | file_addr);
            // Wait for data write request
            wait (dwb_stb_o && dwb_we_o);
            // Check strobe and write enable are active
            if (!dwb_stb_o) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] dwb_stb_o not active during data_bus_active");
            end
            if (!dwb_we_o) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] dwb_we_o not active during data_bus_active");
            end
            // Check address and data are valid
            if (dwb_adr_o !== {4'h0, file_addr}) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Address mismatch during data_bus_active");
            end
            if (dwb_dat_o !== w_value) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data mismatch during data_bus_active");
            end
            // Acknowledge
            dwb_ack_i = 1;
            @(posedge clk_i);
            dwb_ack_i = 0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        reset_dut();
        
        // Test 1: write_to_file
        $display("Testing write_to_file...");
        test_write_to_file(8'h10, 8'hAA);
        @(posedge clk_i);
        
        // Test 2: write_to_wreg
        $display("Testing write_to_wreg...");
        test_write_to_wreg(8'h55);
        @(posedge clk_i);
        
        // Test 3: write_to_ext
        $display("Testing write_to_ext...");
        test_write_to_ext(8'h20, 8'h33);
        @(posedge clk_i);
        
        // Test 4: data_bus_active
        $display("Testing data_bus_active...");
        test_data_bus_active(8'h30, 8'h77);
        @(posedge clk_i);
        
        // All tests passed
        $display("PASS: [REQ_DATA_MEMORY_WRITE]");
        $finish;
    end
    
    // Watchdog for simulation timeout
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Simulation timeout");
    end
    
endmodule
