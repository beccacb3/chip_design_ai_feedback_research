`timescale 1ns/1ps

module tb_REQ_WRITE_DISABLED;
    // Parameters matching DUT defaults
    parameter ADDR_WIDTH = 4;
    parameter DATA_WIDTH = 8;
    parameter DEPTH = 16;
    
    // DUT signals
    logic clk;
    logic we;
    logic [ADDR_WIDTH-1:0] a;
    logic [ADDR_WIDTH-1:0] dpra;
    logic [DATA_WIDTH-1:0] di;
    logic [DATA_WIDTH-1:0] dpo;
    
    // Testbench control
    integer i;
    logic [DATA_WIDTH-1:0] expected_mem [DEPTH];
    logic [DATA_WIDTH-1:0] read_data;
    
    // Clock generation - 10ns period
    initial clk = 0;
    always #5 clk = ~clk;
    
    // DUT instantiation
    raminfr #(
        .addr_width(ADDR_WIDTH),
        .data_width(DATA_WIDTH),
        .depth(DEPTH)
    ) dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );
    
    // Task to initialize memory through legal writes
    task initialize_memory();
        begin
            // Write known values to all addresses
            for (i = 0; i < DEPTH; i = i + 1) begin
                @(negedge clk);
                we = 1'b1;
                a = i[ADDR_WIDTH-1:0];
                di = i[7:0];  // Use address as data pattern
                expected_mem[i] = i[7:0];
            end
            @(negedge clk);
            we = 1'b0;
        end
    endtask
    
    // Task to check read value
    task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected);
        begin
            dpra = addr;
            #1;  // Small delay for combinational read
            if (dpo !== expected) begin
                $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Read mismatch at address %0d: expected %0d, got %0d", 
                       addr, expected, dpo);
            end
        end
    endtask
    
    // Task to perform write attempt with we=0
    task write_disabled(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
        begin
            @(negedge clk);
            we = 1'b0;
            a = addr;
            di = data;
            @(posedge clk);
            #1;  // Wait for write edge to pass
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 1'b0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Initialize expected memory model
        for (i = 0; i < DEPTH; i = i + 1) begin
            expected_mem[i] = 0;
        end
        
        // Initialize memory with known values
        initialize_memory();
        
        // Test scenario: disabled_zero_data
        // Attempt to write zero data with we=0
        write_disabled(4'd0, 8'h00);
        check_read(4'd0, expected_mem[0]);
        
        // Test scenario: disabled_nonzero_data
        // Attempt to write non-zero data with we=0
        write_disabled(4'd5, 8'hA5);
        check_read(4'd5, expected_mem[5]);
        
        // Additional corner cases
        
        // Test all addresses with zero data
        for (i = 0; i < DEPTH; i = i + 1) begin
            write_disabled(i[ADDR_WIDTH-1:0], 8'h00);
            check_read(i[ADDR_WIDTH-1:0], expected_mem[i]);
        end
        
        // Test all addresses with non-zero data
        for (i = 0; i < DEPTH; i = i + 1) begin
            write_disabled(i[ADDR_WIDTH-1:0], 8'hFF);
            check_read(i[ADDR_WIDTH-1:0], expected_mem[i]);
        end
        
        // Test boundary addresses
        write_disabled(4'd0, 8'h55);
        check_read(4'd0, expected_mem[0]);
        
        write_disabled(4'd15, 8'hAA);
        check_read(4'd15, expected_mem[15]);
        
        // Test consecutive disabled writes to same address
        write_disabled(4'd3, 8'h11);
        write_disabled(4'd3, 8'h22);
        write_disabled(4'd3, 8'h33);
        check_read(4'd3, expected_mem[3]);
        
        // Verify memory still contains original data after all disabled writes
        for (i = 0; i < DEPTH; i = i + 1) begin
            check_read(i[ADDR_WIDTH-1:0], expected_mem[i]);
        end
        
        // Final verification - ensure we can still write after disabled writes
        @(negedge clk);
        we = 1'b1;
        a = 4'd7;
        di = 8'h77;
        expected_mem[7] = 8'h77;
        @(negedge clk);
        we = 1'b0;
        check_read(4'd7, 8'h77);
        
        $display("PASS: [REQ_WRITE_DISABLED]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Testbench timeout");
    end
    
endmodule
