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
    integer timeout_count;
    integer fetch_count;
    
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
    
    // Task: Reset DUT with extended reset period
    task reset_dut;
        begin
            rst_i = 1;
            int_i = 2'b00;
            inte_i = 2'b00;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 0;
            // Extended reset period to ensure full initialization
            repeat (30) @(posedge clk_i);
            rst_i = 0;
            // Wait for DUT to stabilize after reset
            repeat (5) @(posedge clk_i);
        end
    endtask
    
    // Task: Wait for instruction fetch with longer timeout
    task wait_for_instruction_fetch;
        begin
            timeout_count = 0;
            // Wait for strobe to be asserted
            while (!(iwb_stb_o && !iwb_we_o)) begin
                @(posedge clk_i);
                timeout_count = timeout_count + 1;
                if (timeout_count > 2000) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Timeout waiting for instruction fetch");
                end
            end
        end
    endtask
    
    // Task: Fetch instruction from instruction memory
    task fetch_instruction;
        input [15:0] instr;
        begin
            // Wait for instruction fetch request
            wait_for_instruction_fetch();
            // Provide instruction data and acknowledge in same cycle
            iwb_dat_i = instr;
            iwb_ack_i = 1;
            @(posedge clk_i);
            iwb_ack_i = 0;
            iwb_dat_i = 16'h0000;
            // Wait for strobe to deassert
            timeout_count = 0;
            while (iwb_stb_o) begin
                @(posedge clk_i);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Instruction fetch strobe not deasserting");
                end
            end
        end
    endtask
    
    // Task: Wait for data write with timeout
    task wait_for_data_write;
        begin
            timeout_count = 0;
            while (!(dwb_stb_o && dwb_we_o)) begin
                @(posedge clk_i);
                timeout_count = timeout_count + 1;
                if (timeout_count > 2000) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Timeout waiting for data write");
                end
            end
        end
    endtask
    
    // Task: Handle data memory write
    task handle_data_write;
        input [7:0] expected_data;
        input [DSIZ-1:0] expected_addr;
        begin
            // Wait for data write request
            wait_for_data_write();
            // Check address
            if (dwb_adr_o !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data write address mismatch. Expected %h, got %h", expected_addr, dwb_adr_o);
            end
            // Check data
            if (dwb_dat_o !== expected_data) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data write value mismatch. Expected %h, got %h", expected_data, dwb_dat_o);
            end
            // Check strobe and write enable
            if (!dwb_stb_o) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] dwb_stb_o not active during write");
            end
            if (!dwb_we_o) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] dwb_we_o not active during write");
            end
            // Acknowledge the write
            dwb_ack_i = 1;
            @(posedge clk_i);
            dwb_ack_i = 0;
            // Wait for strobe to deassert
            timeout_count = 0;
            while (dwb_stb_o) begin
                @(posedge clk_i);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data write strobe not deasserting");
                end
            end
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
        end
    endtask
    
    // Task: Test write to external memory (extended address)
    task test_write_to_ext;
        input [7:0] ext_addr;
        input [7:0] w_value;
        begin
            // Load W register
            fetch_instruction(16'h0E00 | w_value);
            // Execute MOVWF with extended address
            fetch_instruction(16'h0080 | ext_addr);
            // Handle data write
            handle_data_write(w_value, {4'h0, ext_addr});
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
            wait_for_data_write();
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
            // Wait for strobe to deassert
            timeout_count = 0;
            while (dwb_stb_o) begin
                @(posedge clk_i);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data write strobe not deasserting after data_bus_active");
                end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize instruction memory with NOPs (0x0000)
        for (int i = 0; i < 256; i++) begin
            instr_mem[i] = 16'h0000;
        end
        
        // Initialize data memory
        for (int i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end
        
        // Reset DUT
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
    
    // Watchdog for simulation timeout (extended to 200us)
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Simulation timeout");
    end
    
endmodule
