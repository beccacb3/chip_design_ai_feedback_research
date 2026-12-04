`timescale 1ns/1ps

module tb_REQ_MEMORY_ADDRESS_RECEPTION;
    // DUT signals
    reg scl = 1;
    wire sda;
    reg sda_drive = 1;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA bidirectional control
    assign sda = sda_drive;
    
    // Testbench control
    integer errors = 0;
    reg [7:0] received_byte;
    reg [7:0] mem_addr;
    reg [7:0] mem_data;
    
    // I2C timing
    localparam HALF_PERIOD = 5;
    localparam BIT_PERIOD = 10;
    
    // Tasks
    task i2c_start;
        begin
            sda_drive = 1;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            sda_drive = 0;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task i2c_stop;
        begin
            sda_drive = 0;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            sda_drive = 1;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task i2c_write_byte(input [7:0] data);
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
    
    task i2c_read_ack;
        begin
            sda_drive = 1; // Release SDA
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            received_byte = sda;
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task i2c_read_byte(output [7:0] data);
        integer i;
        begin
            sda_drive = 1; // Release SDA
            for (i = 7; i >= 0; i--) begin
                #(HALF_PERIOD);
                scl = 1;
                #(HALF_PERIOD);
                data[i] = sda;
                scl = 0;
                #(HALF_PERIOD);
            end
        end
    endtask
    
    task i2c_write_ack;
        begin
            sda_drive = 0;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
            sda_drive = 1;
        end
    endtask
    
    task i2c_write_nack;
        begin
            sda_drive = 1;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    // Test scenarios
    task test_implemented_memory_address;
        begin
            $display("Testing implemented memory address (0-15)...");
            i2c_start();
            i2c_write_byte(8'h20); // Address 0x10 with write bit
            i2c_read_ack();
            if (received_byte !== 0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address not acknowledged");
            end
            
            // Test address 0
            i2c_write_byte(8'h00);
            i2c_read_ack();
            if (received_byte !== 0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 0 not acknowledged");
            end
            
            // Test address 15
            i2c_write_byte(8'h0F);
            i2c_read_ack();
            if (received_byte !== 0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 15 not acknowledged");
            end
            
            i2c_stop();
            #(BIT_PERIOD);
        end
    endtask
    
    task test_acknowledged_out_of_range_address;
        begin
            $display("Testing acknowledged out-of-range address (16-255)...");
            i2c_start();
            i2c_write_byte(8'h20); // Address 0x10 with write bit
            i2c_read_ack();
            if (received_byte !== 0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address not acknowledged");
            end
            
            // Test address 16 (first out-of-range)
            i2c_write_byte(8'h10);
            i2c_read_ack();
            if (received_byte !== 0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 16 should be acknowledged");
            end
            
            // Test address 255 (max out-of-range)
            i2c_write_byte(8'hFF);
            i2c_read_ack();
            if (received_byte !== 0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 255 should be acknowledged");
            end
            
            i2c_stop();
            #(BIT_PERIOD);
        end
    endtask
    
    task test_rejected_address;
        begin
            $display("Testing rejected address (16-255)...");
            i2c_start();
            i2c_write_byte(8'h20); // Address 0x10 with write bit
            i2c_read_ack();
            if (received_byte !== 0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address not acknowledged");
            end
            
            // Test address 16 (first out-of-range)
            i2c_write_byte(8'h10);
            i2c_read_ack();
            if (received_byte !== 0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 16 should be acknowledged");
            end
            
            // Test address 17 (second out-of-range)
            i2c_write_byte(8'h11);
            i2c_read_ack();
            if (received_byte !== 0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 17 should be acknowledged");
            end
            
            i2c_stop();
            #(BIT_PERIOD);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        scl = 1;
        sda_drive = 1;
        #(BIT_PERIOD);
        
        // Run tests
        test_implemented_memory_address();
        test_acknowledged_out_of_range_address();
        test_rejected_address();
        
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
