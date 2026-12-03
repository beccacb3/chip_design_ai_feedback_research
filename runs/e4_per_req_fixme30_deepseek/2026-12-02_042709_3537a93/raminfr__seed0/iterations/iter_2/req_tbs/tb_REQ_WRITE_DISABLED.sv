`timescale 1ns/1ps

module tb_REQ_WRITE_DISABLED;
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;
    
    logic clk;
    logic we;
    logic [addr_width-1:0] a;
    logic [addr_width-1:0] dpra;
    logic [data_width-1:0] di;
    logic [data_width-1:0] dpo;
    
    // DUT instantiation
    raminfr #(
        .addr_width(addr_width),
        .data_width(data_width),
        .depth(depth)
    ) dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to write data
    task write_data(input [addr_width-1:0] addr, input [data_width-1:0] data);
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        @(posedge clk);
        #1;
        we = 0;
        a = 0;
        di = 0;
    endtask
    
    // Task to read data
    task read_data(input [addr_width-1:0] addr, output [data_width-1:0] data);
        @(negedge clk);
        dpra = addr;
        #2;  // Allow combinational path to settle
        data = dpo;
    endtask
    
    // Task to attempt disabled write
    task attempt_disabled_write(input [addr_width-1:0] addr, input [data_width-1:0] data);
        @(negedge clk);
        we = 0;
        a = addr;
        di = data;
        @(posedge clk);
        #1;
        we = 0;
        a = 0;
        di = 0;
    endtask
    
    // Task to verify memory content
    task verify_memory(input [addr_width-1:0] addr, input [data_width-1:0] expected, input string test_name);
        logic [data_width-1:0] read_val;
        read_data(addr, read_val);
        if (read_val !== expected) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] %s - Address %0d: expected %h, got %h", 
                   test_name, addr, expected, read_val);
        end
    endtask
    
    // Test disabled write with zero data
    task test_disabled_zero_data();
        // Initialize addresses 0 and 1
        write_data(4'h0, 8'hA5);
        verify_memory(4'h0, 8'hA5, "Initial write addr 0");
        
        write_data(4'h1, 8'h3C);
        verify_memory(4'h1, 8'h3C, "Initial write addr 1");
        
        // Attempt disabled writes with zero data
        attempt_disabled_write(4'h0, 8'h00);
        verify_memory(4'h0, 8'hA5, "Disabled write zero data addr 0");
        
        attempt_disabled_write(4'h1, 8'h00);
        verify_memory(4'h1, 8'h3C, "Disabled write zero data addr 1");
    endtask
    
    // Test disabled write with non-zero data
    task test_disabled_nonzero_data();
        // Initialize addresses 2 and 3
        write_data(4'h2, 8'h5A);
        verify_memory(4'h2, 8'h5A, "Initial write addr 2");
        
        write_data(4'h3, 8'h1E);
        verify_memory(4'h3, 8'h1E, "Initial write addr 3");
        
        // Attempt disabled writes with non-zero data
        attempt_disabled_write(4'h2, 8'hFF);
        verify_memory(4'h2, 8'h5A, "Disabled write non-zero data addr 2");
        
        attempt_disabled_write(4'h3, 8'hE1);
        verify_memory(4'h3, 8'h1E, "Disabled write non-zero data addr 3");
    endtask
    
    // Test all addresses
    task test_all_addresses();
        logic [data_width-1:0] expected;
        
        for (int i = 0; i < depth; i++) begin
            // Initialize each address with unique value
            expected = i[data_width-1:0];
            write_data(i[addr_width-1:0], expected);
            verify_memory(i[addr_width-1:0], expected, "Initial write all addresses");
            
            // Attempt disabled write with different data
            attempt_disabled_write(i[addr_width-1:0], ~expected);
            verify_memory(i[addr_width-1:0], expected, "Disabled write all addresses");
        end
    endtask
    
    // Test edge cases
    task test_edge_cases();
        // Test address 5 with same address for read and write
        write_data(4'h5, 8'h77);
        verify_memory(4'h5, 8'h77, "Initial write addr 5");
        
        // Set read address to same as write address
        @(negedge clk);
        dpra = 4'h5;
        #2;
        
        // Attempt disabled write to same address
        attempt_disabled_write(4'h5, 8'h88);
        verify_memory(4'h5, 8'h77, "Disabled write same addr as read");
        
        // Test multiple clock cycles with we=0
        write_data(4'h6, 8'h99);
        verify_memory(4'h6, 8'h99, "Initial write addr 6");
        
        @(negedge clk);
        we = 0;
        a = 4'h6;
        di = 8'h66;
        repeat (3) @(posedge clk);
        #1;
        we = 0;
        a = 0;
        di = 0;
        verify_memory(4'h6, 8'h99, "Disabled write multiple cycles");
        
        // Test boundary addresses
        write_data(4'hF, 8'h0F);
        verify_memory(4'hF, 8'h0F, "Initial write addr F");
        
        attempt_disabled_write(4'hF, 8'hF0);
        verify_memory(4'hF, 8'h0F, "Disabled write boundary F");
        
        write_data(4'h0, 8'h01);
        verify_memory(4'h0, 8'h01, "Initial write addr 0 boundary");
        
        attempt_disabled_write(4'h0, 8'h10);
        verify_memory(4'h0, 8'h01, "Disabled write boundary 0");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Wait for initialization
        #20;
        
        // Run all tests
        test_disabled_zero_data();
        test_disabled_nonzero_data();
        test_all_addresses();
        test_edge_cases();
        
        $display("PASS: [REQ_WRITE_DISABLED]");
        $finish;
    end
    
endmodule
