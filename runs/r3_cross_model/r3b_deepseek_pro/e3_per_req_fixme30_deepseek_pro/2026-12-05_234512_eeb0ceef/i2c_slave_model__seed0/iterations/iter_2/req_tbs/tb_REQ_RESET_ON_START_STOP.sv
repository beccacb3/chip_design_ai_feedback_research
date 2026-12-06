`timescale 1ns / 1ps

module tb_REQ_RESET_ON_START_STOP;
    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Clock generation
    localparam CLK_PERIOD = 1000; // 1us period => 1MHz
    localparam HALF_CLK = CLK_PERIOD / 2;

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Pull-up for sda (weak pull-up to model open-drain)
    pullup(sda);

    // Master drive signals
    reg sda_master_out;
    reg sda_master_oe; // 1 = drive, 0 = release (high-Z)

    assign sda = sda_master_oe ? sda_master_out : 1'bz;

    // Task to generate start condition
    task automatic gen_start;
        begin
            // Ensure bus is idle (both high)
            sda_master_oe = 1'b1;
            sda_master_out = 1'b1;
            scl = 1'b1;
            #(HALF_CLK);
            // SDA goes low while SCL is high
            sda_master_out = 1'b0;
            #(HALF_CLK);
            // Then SCL goes low
            scl = 1'b0;
            #(HALF_CLK);
        end
    endtask

    // Task to generate stop condition
    task automatic gen_stop;
        begin
            // Ensure SCL is low first
            scl = 1'b0;
            sda_master_oe = 1'b1;
            sda_master_out = 1'b0;
            #(HALF_CLK);
            // SCL goes high
            scl = 1'b1;
            #(HALF_CLK);
            // SDA goes high while SCL is high
            sda_master_out = 1'b1;
            #(HALF_CLK);
            // Release SDA
            sda_master_oe = 1'b0;
            #(HALF_CLK);
        end
    endtask

    // Task to send a byte and optionally check ack
    task automatic send_byte(input [7:0] data, output ack);
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                sda_master_oe = 1'b1;
                sda_master_out = data[i];
                #(HALF_CLK/2);
                scl = 1'b1;
                #(HALF_CLK);
                scl = 1'b0;
                #(HALF_CLK/2);
            end
            // Release SDA for ack
            sda_master_oe = 1'b0;
            #(HALF_CLK/2);
            scl = 1'b1;
            #(HALF_CLK/2);
            // Sample ack in middle of high period
            ack = sda;
            #(HALF_CLK/2);
            scl = 1'b0;
            #(HALF_CLK/2);
        end
    endtask

    // Task to read a byte and send ack/nack
    task automatic read_byte(output [7:0] data, input send_ack);
        integer i;
        begin
            sda_master_oe = 1'b0; // Release SDA
            for (i = 7; i >= 0; i = i - 1) begin
                #(HALF_CLK/2);
                scl = 1'b1;
                #(HALF_CLK/2);
                data[i] = sda;
                #(HALF_CLK/2);
                scl = 1'b0;
                #(HALF_CLK/2);
            end
            // Send ack/nack
            sda_master_oe = 1'b1;
            sda_master_out = ~send_ack; // 0 = ack, 1 = nack
            #(HALF_CLK/2);
            scl = 1'b1;
            #(HALF_CLK);
            scl = 1'b0;
            #(HALF_CLK/2);
            sda_master_oe = 1'b0;
        end
    endtask

    // Task to check DUT internal state
    task automatic check_idle_state;
        reg [2:0] state_val;
        reg sda_o_val;
        reg ld_val;
        begin
            // Access internal signals via hierarchical path
            state_val = dut.state;
            sda_o_val = dut.sda_o;
            ld_val = dut.ld;

            if (state_val !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] FSM not in idle state after reset condition. Expected 3'b000, got %b", state_val);
            end
            if (sda_o_val !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] sda_o not released (not 1) after reset condition. Expected 1, got %b", sda_o_val);
            end
            if (ld_val !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] ld (load bit counter) not asserted after reset condition. Expected 1, got %b", ld_val);
            end
        end
    endtask

    // Task to drive DUT to a non-idle state (e.g., after address match)
    task automatic drive_to_non_idle;
        reg ack;
        begin
            // Send start
            gen_start();
            // Send address + write bit (0)
            send_byte({I2C_ADR, 1'b0}, ack);
            // DUT should be in slave_ack or get_mem_adr state now
        end
    endtask

    // Task to drive DUT to data state (after memory address)
    task automatic drive_to_data_state;
        reg ack;
        begin
            drive_to_non_idle();
            // Send memory address
            send_byte(8'h00, ack);
            // DUT should be in data state now
        end
    endtask

    // ============================================
    // Test: start_reset
    // ============================================
    task automatic test_start_reset;
        reg ack;
        reg [2:0] state_val;
        begin
            $display("Running test_start_reset...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Drive DUT to a non-idle state (e.g., after address match)
            drive_to_non_idle();

            // Verify DUT is not in idle
            state_val = dut.state;
            if (state_val === 3'b000) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should not be in idle before start reset test");
            end

            // Now generate a start condition while in non-idle state
            // This should reset the FSM to idle
            // SCL is currently low after the address byte
            // Bring SCL high, then SDA high, then SDA low (start)
            scl = 1'b1;
            sda_master_oe = 1'b1;
            sda_master_out = 1'b1;
            #(HALF_CLK/2);
            sda_master_out = 1'b0; // Start condition
            #(HALF_CLK/2);
            scl = 1'b0;
            #(HALF_CLK);

            // Now check that DUT is in idle state
            check_idle_state();

            $display("test_start_reset PASSED");
        end
    endtask

    // ============================================
    // Test: stop_reset
    // ============================================
    task automatic test_stop_reset;
        reg ack;
        reg [2:0] state_val;
        begin
            $display("Running test_stop_reset...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Drive DUT to a non-idle state (e.g., after address match)
            drive_to_non_idle();

            // Verify DUT is not in idle
            state_val = dut.state;
            if (state_val === 3'b000) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should not be in idle before stop reset test");
            end

            // Now generate a stop condition
            // SCL is currently low after the address byte
            // Bring SDA low, then SCL high, then SDA high (stop)
            sda_master_oe = 1'b1;
            sda_master_out = 1'b0;
            #(HALF_CLK/2);
            scl = 1'b1;
            #(HALF_CLK/2);
            sda_master_out = 1'b1; // Stop condition
            #(HALF_CLK/2);
            scl = 1'b0;
            sda_master_oe = 1'b0;
            #(HALF_CLK);

            // Now check that DUT is in idle state
            check_idle_state();

            $display("test_stop_reset PASSED");
        end
    endtask

    // ============================================
    // Test: start_reset from data state
    // ============================================
    task automatic test_start_reset_from_data;
        reg ack;
        reg [2:0] state_val;
        begin
            $display("Running test_start_reset_from_data...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Drive DUT to data state
            drive_to_data_state();

            // Verify DUT is in data state
            state_val = dut.state;
            if (state_val !== 3'b100) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in data state before start reset test, got %b", state_val);
            end

            // Generate a start condition (repeated start)
            // SCL is low, bring SDA high, then SCL high, then SDA low
            sda_master_oe = 1'b1;
            sda_master_out = 1'b1;
            #(HALF_CLK/2);
            scl = 1'b1;
            #(HALF_CLK/2);
            sda_master_out = 1'b0; // Start
            #(HALF_CLK/2);
            scl = 1'b0;
            #(HALF_CLK/2);

            // Check idle state
            check_idle_state();

            $display("test_start_reset_from_data PASSED");
        end
    endtask

    // ============================================
    // Test: stop_reset from data state
    // ============================================
    task automatic test_stop_reset_from_data;
        reg ack;
        reg [2:0] state_val;
        begin
            $display("Running test_stop_reset_from_data...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Drive DUT to data state
            drive_to_data_state();

            // Verify DUT is in data state
            state_val = dut.state;
            if (state_val !== 3'b100) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in data state before stop reset test, got %b", state_val);
            end

            // Generate a stop condition
            // SCL is low, bring SDA low, then SCL high, then SDA high
            sda_master_oe = 1'b1;
            sda_master_out = 1'b0;
            #(HALF_CLK/2);
            scl = 1'b1;
            #(HALF_CLK/2);
            sda_master_out = 1'b1; // Stop
            #(HALF_CLK/2);
            scl = 1'b0;
            sda_master_oe = 1'b0;
            #(HALF_CLK/2);

            // Check idle state
            check_idle_state();

            $display("test_stop_reset_from_data PASSED");
        end
    endtask

    // ============================================
    // Test: start_reset during read operation
    // ============================================
    task automatic test_start_reset_during_read;
        reg ack;
        reg [7:0] read_data;
        reg [2:0] state_val;
        begin
            $display("Running test_start_reset_during_read...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Start a read transaction
            gen_start();
            // Send address + read bit (1)
            send_byte({I2C_ADR, 1'b1}, ack);
            // DUT should be in data state, sending data
            state_val = dut.state;
            if (state_val !== 3'b100) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in data state during read, got %b", state_val);
            end

            // Read one full byte to complete the data phase and reach data_ack state
            // This ensures the DUT releases SDA and the master controls the bus
            read_byte(read_data, 1'b0); // Send ACK

            // After the ACK, SCL is low and the master controls SDA
            // Now generate a start condition (repeated start)
            sda_master_oe = 1'b1;
            sda_master_out = 1'b1;
            #(HALF_CLK/2);
            scl = 1'b1;
            #(HALF_CLK/2);
            sda_master_out = 1'b0; // Start
            #(HALF_CLK/2);
            scl = 1'b0;
            #(HALF_CLK/2);

            // Check idle state
            check_idle_state();

            $display("test_start_reset_during_read PASSED");
        end
    endtask

    // ============================================
    // Test: stop_reset during read operation
    // ============================================
    task automatic test_stop_reset_during_read;
        reg ack;
        reg [7:0] read_data;
        reg [2:0] state_val;
        begin
            $display("Running test_stop_reset_during_read...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Start a read transaction
            gen_start();
            // Send address + read bit (1)
            send_byte({I2C_ADR, 1'b1}, ack);
            // DUT should be in data state, sending data
            state_val = dut.state;
            if (state_val !== 3'b100) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in data state during read, got %b", state_val);
            end

            // Read one full byte to complete the data phase and reach data_ack state
            read_byte(read_data, 1'b0); // Send ACK

            // After the ACK, SCL is low and the master controls SDA
            // Now generate a stop condition
            sda_master_oe = 1'b1;
            sda_master_out = 1'b0;
            #(HALF_CLK/2);
            scl = 1'b1;
            #(HALF_CLK/2);
            sda_master_out = 1'b1; // Stop
            #(HALF_CLK/2);
            scl = 1'b0;
            sda_master_oe = 1'b0;
            #(HALF_CLK/2);

            // Check idle state
            check_idle_state();

            $display("test_stop_reset_during_read PASSED");
        end
    endtask

    // ============================================
    // Test: Multiple start conditions
    // ============================================
    task automatic test_multiple_starts;
        reg ack;
        reg [2:0] state_val;
        integer i;
        begin
            $display("Running test_multiple_starts...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Drive to non-idle
            drive_to_non_idle();

            // Generate multiple start conditions
            for (i = 0; i < 3; i = i + 1) begin
                // Generate start
                sda_master_oe = 1'b1;
                sda_master_out = 1'b1;
                #(HALF_CLK/2);
                scl = 1'b1;
                #(HALF_CLK/2);
                sda_master_out = 1'b0; // Start
                #(HALF_CLK/2);
                scl = 1'b0;
                #(HALF_CLK/2);

                // Check idle state
                check_idle_state();

                // Drive to non-idle again (if not last iteration)
                if (i < 2) begin
                    // Send address to move out of idle
                    send_byte({I2C_ADR, 1'b0}, ack);
                end
            end

            $display("test_multiple_starts PASSED");
        end
    endtask

    // ============================================
    // Test: Multiple stop conditions
    // ============================================
    task automatic test_multiple_stops;
        reg ack;
        reg [2:0] state_val;
        integer i;
        begin
            $display("Running test_multiple_stops...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Drive to non-idle
            drive_to_non_idle();

            // Generate multiple stop conditions
            for (i = 0; i < 3; i = i + 1) begin
                // Generate stop
                sda_master_oe = 1'b1;
                sda_master_out = 1'b0;
                #(HALF_CLK/2);
                scl = 1'b1;
                #(HALF_CLK/2);
                sda_master_out = 1'b1; // Stop
                #(HALF_CLK/2);
                scl = 1'b0;
                sda_master_oe = 1'b0;
                #(HALF_CLK/2);

                // Check idle state
                check_idle_state();

                // Drive to non-idle again (if not last iteration)
                if (i < 2) begin
                    // Send start and address to move out of idle
                    gen_start();
                    send_byte({I2C_ADR, 1'b0}, ack);
                end
            end

            $display("test_multiple_stops PASSED");
        end
    endtask

    // ============================================
    // Test: Start condition during address reception
    // ============================================
    task automatic test_start_during_address;
        reg ack;
        reg [2:0] state_val;
        reg [7:0] addr_byte;
        integer i;
        begin
            $display("Running test_start_during_address...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Send start
            gen_start();

            // Pre-compute the address byte to avoid part-select on concatenation
            addr_byte = {I2C_ADR, 1'b0};

            // Send only 4 bits of address, then generate start
            for (i = 7; i >= 4; i = i - 1) begin
                sda_master_oe = 1'b1;
                sda_master_out = addr_byte[i];
                #(HALF_CLK/2);
                scl = 1'b1;
                #(HALF_CLK);
                scl = 1'b0;
                #(HALF_CLK/2);
            end

            // Now generate a start condition
            sda_master_oe = 1'b1;
            sda_master_out = 1'b1;
            #(HALF_CLK/2);
            scl = 1'b1;
            #(HALF_CLK/2);
            sda_master_out = 1'b0; // Start
            #(HALF_CLK/2);
            scl = 1'b0;
            #(HALF_CLK/2);

            // Check idle state
            check_idle_state();

            $display("test_start_during_address PASSED");
        end
    endtask

    // ============================================
    // Test: Stop condition during address reception
    // ============================================
    task automatic test_stop_during_address;
        reg ack;
        reg [2:0] state_val;
        reg [7:0] addr_byte;
        integer i;
        begin
            $display("Running test_stop_during_address...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Send start
            gen_start();

            // Pre-compute the address byte to avoid part-select on concatenation
            addr_byte = {I2C_ADR, 1'b0};

            // Send only 4 bits of address, then generate stop
            for (i = 7; i >= 4; i = i - 1) begin
                sda_master_oe = 1'b1;
                sda_master_out = addr_byte[i];
                #(HALF_CLK/2);
                scl = 1'b1;
                #(HALF_CLK);
                scl = 1'b0;
                #(HALF_CLK/2);
            end

            // Now generate a stop condition
            sda_master_oe = 1'b1;
            sda_master_out = 1'b0;
            #(HALF_CLK/2);
            scl = 1'b1;
            #(HALF_CLK/2);
            sda_master_out = 1'b1; // Stop
            #(HALF_CLK/2);
            scl = 1'b0;
            sda_master_oe = 1'b0;
            #(HALF_CLK/2);

            // Check idle state
            check_idle_state();

            $display("test_stop_during_address PASSED");
        end
    endtask

    // ============================================
    // Test: Start condition during data write
    // ============================================
    task automatic test_start_during_data_write;
        reg ack;
        reg [2:0] state_val;
        integer i;
        begin
            $display("Running test_start_during_data_write...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Drive to data state
            drive_to_data_state();

            // Send only 4 bits of data, then generate start
            for (i = 7; i >= 4; i = i - 1) begin
                sda_master_oe = 1'b1;
                sda_master_out = 1'b0; // Send zeros
                #(HALF_CLK/2);
                scl = 1'b1;
                #(HALF_CLK);
                scl = 1'b0;
                #(HALF_CLK/2);
            end

            // Now generate a start condition
            sda_master_oe = 1'b1;
            sda_master_out = 1'b1;
            #(HALF_CLK/2);
            scl = 1'b1;
            #(HALF_CLK/2);
            sda_master_out = 1'b0; // Start
            #(HALF_CLK/2);
            scl = 1'b0;
            #(HALF_CLK/2);

            // Check idle state
            check_idle_state();

            $display("test_start_during_data_write PASSED");
        end
    endtask

    // ============================================
    // Test: Stop condition during data write
    // ============================================
    task automatic test_stop_during_data_write;
        reg ack;
        reg [2:0] state_val;
        integer i;
        begin
            $display("Running test_stop_during_data_write...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Drive to data state
            drive_to_data_state();

            // Send only 4 bits of data, then generate stop
            for (i = 7; i >= 4; i = i - 1) begin
                sda_master_oe = 1'b1;
                sda_master_out = 1'b0; // Send zeros
                #(HALF_CLK/2);
                scl = 1'b1;
                #(HALF_CLK);
                scl = 1'b0;
                #(HALF_CLK/2);
            end

            // Now generate a stop condition
            sda_master_oe = 1'b1;
            sda_master_out = 1'b0;
            #(HALF_CLK/2);
            scl = 1'b1;
            #(HALF_CLK/2);
            sda_master_out = 1'b1; // Stop
            #(HALF_CLK/2);
            scl = 1'b0;
            sda_master_oe = 1'b0;
            #(HALF_CLK/2);

            // Check idle state
            check_idle_state();

            $display("test_stop_during_data_write PASSED");
        end
    endtask

    // ============================================
    // Test: Start condition during data read
    // ============================================
    task automatic test_start_during_data_read;
        reg ack;
        reg [7:0] read_data;
        reg [2:0] state_val;
        integer i;
        begin
            $display("Running test_start_during_data_read...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Start a read transaction
            gen_start();
            // Send address + read bit (1)
            send_byte({I2C_ADR, 1'b1}, ack);
            // DUT should be in data state, sending data

            // Read only 4 bits, then generate start
            // During read, the DUT drives SDA. The master must not drive SDA
            // while the DUT is driving it low. We read bits while DUT drives.
            sda_master_oe = 1'b0; // Release SDA
            for (i = 7; i >= 4; i = i - 1) begin
                #(HALF_CLK/2);
                scl = 1'b1;
                #(HALF_CLK/2);
                read_data[i] = sda;
                #(HALF_CLK/2);
                scl = 1'b0;
                #(HALF_CLK/2);
            end

            // At this point, SCL is low. The DUT may still be driving SDA
            // for the next bit. To generate a start condition, the master
            // must take control of SDA. In I2C, the master can drive SDA
            // high even if the slave is driving it low (open-drain contention,
            // the low wins). But for a clean start, we need SDA high then low.
            // We first drive SDA high (overpowering any slave low drive),
            // then create the start condition.
            sda_master_oe = 1'b1;
            sda_master_out = 1'b1;
            #(HALF_CLK/2);
            scl = 1'b1;
            #(HALF_CLK/2);
            sda_master_out = 1'b0; // Start
            #(HALF_CLK/2);
            scl = 1'b0;
            #(HALF_CLK/2);

            // Check idle state
            check_idle_state();

            $display("test_start_during_data_read PASSED");
        end
    endtask

    // ============================================
    // Test: Stop condition during data read
    // ============================================
    task automatic test_stop_during_data_read;
        reg ack;
        reg [7:0] read_data;
        reg [2:0] state_val;
        integer i;
        begin
            $display("Running test_stop_during_data_read...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Start a read transaction
            gen_start();
            // Send address + read bit (1)
            send_byte({I2C_ADR, 1'b1}, ack);
            // DUT should be in data state, sending data

            // Read only 4 bits, then generate stop
            sda_master_oe = 1'b0; // Release SDA
            for (i = 7; i >= 4; i = i - 1) begin
                #(HALF_CLK/2);
                scl = 1'b1;
                #(HALF_CLK/2);
                read_data[i] = sda;
                #(HALF_CLK/2);
                scl = 1'b0;
                #(HALF_CLK/2);
            end

            // Now generate a stop condition
            // Master takes control of SDA, drives low, then SCL high, then SDA high
            sda_master_oe = 1'b1;
            sda_master_out = 1'b0;
            #(HALF_CLK/2);
            scl = 1'b1;
            #(HALF_CLK/2);
            sda_master_out = 1'b1; // Stop
            #(HALF_CLK/2);
            scl = 1'b0;
            sda_master_oe = 1'b0;
            #(HALF_CLK/2);

            // Check idle state
            check_idle_state();

            $display("test_stop_during_data_read PASSED");
        end
    endtask

    // ============================================
    // Test: Start condition from idle (should reset to idle)
    // ============================================
    task automatic test_start_from_idle;
        reg [2:0] state_val;
        begin
            $display("Running test_start_from_idle...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Verify DUT is in idle
            state_val = dut.state;
            if (state_val !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in idle initially, got %b", state_val);
            end

            // Generate a start condition
            gen_start();

            // After start, the FSM is reset to idle per the requirement.
            // Check immediately after the start condition settles.
            #(HALF_CLK);

            // Check idle state
            check_idle_state();

            $display("test_start_from_idle PASSED");
        end
    endtask

    // ============================================
    // Test: Stop condition from idle (should stay idle)
    // ============================================
    task automatic test_stop_from_idle;
        reg [2:0] state_val;
        begin
            $display("Running test_stop_from_idle...");

            // Initialize bus to idle
            scl = 1'b1;
            sda_master_oe = 1'b0;
            #(CLK_PERIOD);

            // Verify DUT is in idle
            state_val = dut.state;
            if (state_val !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in idle initially, got %b", state_val);
            end

            // Generate a stop condition
            gen_stop();

            // After stop, DUT should still be in idle
            #(HALF_CLK);

            // Check idle state
            check_idle_state();

            $display("test_stop_from_idle PASSED");
        end
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        $display("============================================");
        $display("Starting REQ_RESET_ON_START_STOP tests");
        $display("============================================");

        // Initialize
        scl = 1'b1;
        sda_master_oe = 1'b0;
        sda_master_out = 1'b0;
        #(CLK_PERIOD * 2);

        // Run all tests
        test_start_reset();
        test_stop_reset();
        test_start_reset_from_data();
        test_stop_reset_from_data();
        test_start_reset_during_read();
        test_stop_reset_during_read();
        test_multiple_starts();
        test_multiple_stops();
        test_start_during_address();
        test_stop_during_address();
        test_start_during_data_write();
        test_stop_during_data_write();
        test_start_during_data_read();
        test_stop_during_data_read();
        test_start_from_idle();
        test_stop_from_idle();

        $display("============================================");
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_RESET_ON_START_STOP]");
        $display("============================================");
        $finish;
    end

endmodule
