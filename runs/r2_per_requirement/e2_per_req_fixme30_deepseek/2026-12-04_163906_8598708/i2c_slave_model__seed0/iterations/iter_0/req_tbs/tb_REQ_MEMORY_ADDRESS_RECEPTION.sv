`timescale 1ns/1ps

module tb_REQ_MEMORY_ADDRESS_RECEPTION;
    // DUT interface
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'b1;  // default high (released)
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Drive sda with tri-state
    assign sda = sda_drive ? 1'bz : 1'b0;
    
    // Testbench control
    logic [7:0] received_byte;
    logic [7:0] mem_addr;
    logic ack_received;
    integer errors = 0;
    
    // I2C timing
    localparam HALF_PERIOD = 5;
    localparam BIT_PERIOD = 10;
    
    // Tasks
    task wait_half_period;
        #(HALF_PERIOD);
    endtask
    
    task wait_full_period;
        #(BIT_PERIOD);
    endtask
    
    task send_start;
        begin
            sda_drive = 1'b1;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            sda_drive = 1'b0;  // SDA low while SCL high = start
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task send_stop;
        begin
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            sda_drive = 1'b1;  // SDA high while SCL high = stop
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #(HALF_PERIOD);
                scl = 1;
                #(HALF_PERIOD);
                scl = 0;
                #(HALF_PERIOD);
            end
        end
    endtask
    
    task check_ack;
        begin
            sda_drive = 1'b1;  // release SDA
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            ack_received = (sda === 1'b0);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task send_addr_write(input [6:0] addr);
        begin
            send_byte({addr, 1'b0});  // 7-bit address + write bit
            check_ack;
            if (!ack_received) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address not acknowledged");
            end
        end
    endtask
    
    task send_mem_addr(input [7:0] addr);
        begin
            send_byte(addr);
            check_ack;
        end
    endtask
    
    // Test scenarios
    task test_implemented_memory_address;
        begin
            $display("Testing implemented memory address (0-15)");
            send_start;
            send_addr_write(7'b001_0000);
            
            // Test address 0
            send_mem_addr(8'h00);
            if (!ack_received) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address 0x00 should be acknowledged");
            end
            
            // Test address 15
            send_mem_addr(8'h0F);
            if (!ack_received) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address 0x0F should be acknowledged");
            end
            
            send_stop;
        end
    endtask
    
    task test_acknowledged_out_of_range_address;
        begin
            $display("Testing acknowledged out-of-range address (16-255)");
            send_start;
            send_addr_write(7'b001_0000);
            
            // Test address 16 (first out-of-range)
            send_mem_addr(8'h10);
            if (!ack_received) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address 0x10 should be acknowledged (spec says 0-15 valid, but implementation acknowledges all)");
            end
            
            // Test address 255
            send_mem_addr(8'hFF);
            if (!ack_received) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address 0xFF should be acknowledged (spec says 0-15 valid, but implementation acknowledges all)");
            end
            
            send_stop;
        end
    endtask
    
    task test_rejected_address;
        begin
            $display("Testing rejected address (non-matching device address)");
            send_start;
            
            // Send wrong device address
            send_byte(8'b001_0001_0);  // address 0x08 with write bit
            check_ack;
            if (ack_received) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Non-matching address should not be acknowledged");
            end
            
            send_stop;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        scl = 1;
        sda_drive = 1'b1;
        #(BIT_PERIOD);
        
        // Run tests
        test_implemented_memory_address;
        test_acknowledged_out_of_range_address;
        test_rejected_address;
        
        // All tests passed
        $display("PASS: [REQ_MEMORY_ADDRESS_RECEPTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Test timeout");
    end

endmodule
