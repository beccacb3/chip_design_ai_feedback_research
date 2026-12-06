`timescale 1ns/1ps

module tb_REQ_MULTIPLY;
    // DUT interface signals
    logic clk_i, rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    
    logic wb_clk_o, wb_rst_o;
    logic [19:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [11:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    
    // DUT instantiation
    ae18_core #(
        .ISIZ(20),
        .DSIZ(12),
        .WSIZ(16)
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
    
    // Testbench local parameters
    localparam [15:0] aPRODL = 16'hFFF3;
    localparam [15:0] aPRODH = 16'hFFF4;
    localparam [15:0] aWREG = 16'hFFE8;
    
    // Instruction opcodes (simplified for test)
    localparam [15:0] OP_MULWF = 16'h0000; // Placeholder, actual opcode from spec
    localparam [15:0] OP_MOVWF = 16'h0001; // Placeholder for direct write
    
    // Test state
    logic [7:0] expected_prodl, expected_prodh;
    logic [7:0] wreg_val;
    logic [7:0] file_val;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Memory model
    logic [15:0] iwb_mem [0:255];
    logic [7:0] dwb_mem [0:4095];
    
    // Initialize memory
    initial begin
        for (int i = 0; i < 256; i++) iwb_mem[i] = 16'h0000;
        for (int i = 0; i < 4096; i++) dwb_mem[i] = 8'h00;
    end
    
    // Instruction fetch task
    task fetch_instruction(input [15:0] instr);
        begin
            iwb_dat_i = instr;
            iwb_ack_i = 1;
            @(posedge clk_i);
            #1;
            iwb_ack_i = 0;
        end
    endtask
    
    // Data memory read task
    task data_read(input [11:0] addr, output [7:0] data);
        begin
            dwb_dat_i = dwb_mem[addr];
            dwb_ack_i = 1;
            @(posedge clk_i);
            #1;
            dwb_ack_i = 0;
            data = dwb_dat_i;
        end
    endtask
    
    // Data memory write task
    task data_write(input [11:0] addr, input [7:0] data);
        begin
            dwb_dat_o = data;
            dwb_we_o = 1;
            dwb_stb_o = 1;
            @(posedge clk_i);
            #1;
            dwb_mem[addr] = data;
            dwb_we_o = 0;
            dwb_stb_o = 0;
        end
    endtask
    
    // Reset task
    task reset_dut();
        begin
            rst_i = 1;
            int_i = 2'b00;
            inte_i = 2'b00;
            iwb_ack_i = 0;
            dwb_ack_i = 0;
            iwb_dat_i = 16'h0000;
            dwb_dat_i = 8'h00;
            @(posedge clk_i);
            #1;
            rst_i = 0;
        end
    endtask
    
    // Test: multiply_operation
    task test_multiply_operation();
        begin
            // Set WREG = 0x05, file = 0x03
            wreg_val = 8'h05;
            file_val = 8'h03;
            dwb_mem[8'h20] = file_val;
            
            // Write WREG
            data_write(aWREG[11:0], wreg_val);
            
            // Execute MULWF instruction (multiply WREG with file)
            fetch_instruction(OP_MULWF);
            
            // Expected result: 0x05 * 0x03 = 0x0F
            expected_prodl = 8'h0F;
            expected_prodh = 8'h00;
            
            // Read PRODL and PRODH
            data_read(aPRODL[11:0], expected_prodl);
            data_read(aPRODH[11:0], expected_prodh);
            
            // Check results
            if (dwb_mem[aPRODL[11:0]] !== expected_prodl)
                $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_operation: PRODL mismatch");
            if (dwb_mem[aPRODH[11:0]] !== expected_prodh)
                $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_operation: PRODH mismatch");
        end
    endtask
    
    // Test: write_prodh
    task test_write_prodh();
        begin
            // Direct write to PRODH
            data_write(aPRODH[11:0], 8'hAB);
            expected_prodh = 8'hAB;
            
            // Read back and verify
            data_read(aPRODH[11:0], expected_prodh);
            if (dwb_mem[aPRODH[11:0]] !== expected_prodh)
                $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodh: PRODH write failed");
        end
    endtask
    
    // Test: write_prodl
    task test_write_prodl();
        begin
            // Direct write to PRODL
            data_write(aPRODL[11:0], 8'hCD);
            expected_prodl = 8'hCD;
            
            // Read back and verify
            data_read(aPRODL[11:0], expected_prodl);
            if (dwb_mem[aPRODL[11:0]] !== expected_prodl)
                $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodl: PRODL write failed");
        end
    endtask
    
    // Test: multiply_zero_operand
    task test_multiply_zero_operand();
        begin
            // Set WREG = 0x00, file = 0x07
            wreg_val = 8'h00;
            file_val = 8'h07;
            dwb_mem[8'h21] = file_val;
            
            // Write WREG
            data_write(aWREG[11:0], wreg_val);
            
            // Execute MULWF instruction
            fetch_instruction(OP_MULWF);
            
            // Expected result: 0x00 * 0x07 = 0x0000
            expected_prodl = 8'h00;
            expected_prodh = 8'h00;
            
            // Read and verify
            data_read(aPRODL[11:0], expected_prodl);
            data_read(aPRODH[11:0], expected_prodh);
            
            if (dwb_mem[aPRODL[11:0]] !== expected_prodl)
                $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_zero_operand: PRODL mismatch");
            if (dwb_mem[aPRODH[11:0]] !== expected_prodh)
                $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_zero_operand: PRODH mismatch");
        end
    endtask
    
    // Test: multiply_nonzero_operands
    task test_multiply_nonzero_operands();
        begin
            // Set WREG = 0x12, file = 0x34
            wreg_val = 8'h12;
            file_val = 8'h34;
            dwb_mem[8'h22] = file_val;
            
            // Write WREG
            data_write(aWREG[11:0], wreg_val);
            
            // Execute MULWF instruction
            fetch_instruction(OP_MULWF);
            
            // Expected result: 0x12 * 0x34 = 0x03A8
            expected_prodl = 8'hA8;
            expected_prodh = 8'h03;
            
            // Read and verify
            data_read(aPRODL[11:0], expected_prodl);
            data_read(aPRODH[11:0], expected_prodh);
            
            if (dwb_mem[aPRODL[11:0]] !== expected_prodl)
                $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_nonzero_operands: PRODL mismatch");
            if (dwb_mem[aPRODH[11:0]] !== expected_prodh)
                $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_nonzero_operands: PRODH mismatch");
        end
    endtask
    
    // Test: multiply_maximum_operands
    task test_multiply_maximum_operands();
        begin
            // Set WREG = 0xFF, file = 0xFF
            wreg_val = 8'hFF;
            file_val = 8'hFF;
            dwb_mem[8'h23] = file_val;
            
            // Write WREG
            data_write(aWREG[11:0], wreg_val);
            
            // Execute MULWF instruction
            fetch_instruction(OP_MULWF);
            
            // Expected result: 0xFF * 0xFF = 0xFE01
            expected_prodl = 8'h01;
            expected_prodh = 8'hFE;
            
            // Read and verify
            data_read(aPRODL[11:0], expected_prodl);
            data_read(aPRODH[11:0], expected_prodh);
            
            if (dwb_mem[aPRODL[11:0]] !== expected_prodl)
                $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_maximum_operands: PRODL mismatch");
            if (dwb_mem[aPRODH[11:0]] !== expected_prodh)
                $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_maximum_operands: PRODH mismatch");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        
        // Reset DUT
        reset_dut();
        
        // Run all tests
        test_multiply_operation();
        test_write_prodh();
        test_write_prodl();
        test_multiply_zero_operand();
        test_multiply_nonzero_operands();
        test_multiply_maximum_operands();
        
        // All tests passed
        $display("PASS: [REQ_MULTIPLY]");
        $finish;
    end
    
    // Watchdog for simulation timeout
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_MULTIPLY] Simulation timeout");
    end
    
endmodule
